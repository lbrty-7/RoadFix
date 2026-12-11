// Integration tests for ../firestore.rules, run on the Firebase Emulator
// (npm test). Each rule has at least one write that must be allowed and one
// that must be refused, sent straight to Firestore as an attacker would,
// without going through the app.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Bytes,
  Timestamp,
  arrayRemove,
  arrayUnion,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  limit,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

const STAFF_CODE = 'test-staff-code';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-roadfix',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
      host: '127.0.0.1',
      port: 8085,
    },
  });
});

after(async () => {
  await env?.cleanup();
});

// Every test starts from the same data: a citizen, a staff member, the
// staff invite code and one report filed by the citizen.
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'config/staffInviteCode'), { code: STAFF_CODE });
    await setDoc(doc(db, 'users/alice'), { email: 'alice@example.com', role: 'citizen' });
    await setDoc(doc(db, 'users/bob'), { email: 'bob@example.com', role: 'citizen' });
    await setDoc(doc(db, 'users/staff'), { email: 'staff@example.com', role: 'staff' });
    await setDoc(doc(db, 'reports/alice-report'), {
      ...reportFields('alice'),
      createdAt: Timestamp.now(),
    });
  });
});

// A signed-in user. Email verified unless told otherwise.
function signedIn(uid, { verified = true } = {}) {
  return env
    .authenticatedContext(uid, { email: `${uid}@example.com`, email_verified: verified })
    .firestore();
}

function reportFields(uid, overrides = {}) {
  return {
    category: 'pothole',
    description: 'Deep pothole in the right lane',
    latitude: 47.0245,
    longitude: 28.8323,
    status: 'reported',
    upvoterIds: [],
    reporterId: uid,
    hasPhoto: false,
    ...overrides,
  };
}

// Files a report the way ReportService does: the report and the rate-limit
// timestamp in one batch.
function fileReport(db, uid, id, overrides = {}) {
  const batch = writeBatch(db);
  batch.set(doc(db, 'reports', id), { ...reportFields(uid), createdAt: serverTimestamp(), ...overrides });
  batch.set(doc(db, 'rateLimits', uid), { lastReportAt: serverTimestamp() }, { merge: true });
  return batch.commit();
}

function newProfile(db, uid, fields) {
  return setDoc(doc(db, 'users', uid), {
    email: `${uid}@example.com`,
    createdAt: serverTimestamp(),
    termsAcceptedAt: serverTimestamp(),
    ...fields,
  });
}

describe('roles and the staff invite code', () => {
  test('a new user can sign up as a citizen', async () => {
    await assertSucceeds(newProfile(signedIn('carol'), 'carol', { role: 'citizen' }));
  });

  test('a new user cannot give themselves the staff role without the code', async () => {
    await assertFails(newProfile(signedIn('carol'), 'carol', { role: 'staff' }));
  });

  test('a wrong staff invite code is refused', async () => {
    await assertFails(newProfile(signedIn('carol'), 'carol', { role: 'staff', staffCode: 'guess' }));
  });

  test('the right staff invite code makes a staff account', async () => {
    await assertSucceeds(newProfile(signedIn('carol'), 'carol', { role: 'staff', staffCode: STAFF_CODE }));
  });

  test('a citizen cannot change their role afterwards', async () => {
    await assertFails(updateDoc(doc(signedIn('alice'), 'users/alice'), { role: 'staff' }));
  });

  test('a profile can only be created for yourself, with your own email', async () => {
    const db = signedIn('carol');
    await assertFails(newProfile(db, 'dave', { role: 'citizen' }));
    await assertFails(newProfile(db, 'carol', { role: 'citizen', email: 'someone@example.com' }));
  });

  test('nobody can read the staff invite code', async () => {
    await assertFails(getDoc(doc(signedIn('staff'), 'config/staffInviteCode')));
  });

  test('users read only their own profile', async () => {
    await assertSucceeds(getDoc(doc(signedIn('alice'), 'users/alice')));
    await assertFails(getDoc(doc(signedIn('alice'), 'users/bob')));
  });
});

describe('filing a report', () => {
  test('a verified user can file a report', async () => {
    await assertSucceeds(fileReport(signedIn('bob'), 'bob', 'r1'));
  });

  test('a user without a verified email cannot file a report', async () => {
    await assertFails(fileReport(signedIn('bob', { verified: false }), 'bob', 'r1'));
  });

  test('a signed-out visitor cannot file a report', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(fileReport(db, 'bob', 'r1'));
  });

  test('a report cannot be filed in someone else\'s name', async () => {
    await assertFails(fileReport(signedIn('bob'), 'bob', 'r1', { reporterId: 'alice' }));
  });

  test('a new report cannot start resolved or with upvotes', async () => {
    const db = signedIn('bob');
    await assertFails(fileReport(db, 'bob', 'r1', { status: 'resolved' }));
    await assertFails(fileReport(db, 'bob', 'r2', { upvoterIds: ['alice'] }));
  });
});

describe('one report per minute', () => {
  test('a second report within a minute is refused', async () => {
    const db = signedIn('bob');
    await assertSucceeds(fileReport(db, 'bob', 'r1'));
    await assertFails(fileReport(db, 'bob', 'r2'));
  });

  test('a report more than a minute after the last one is allowed', async () => {
    await env.withSecurityRulesDisabled(async (context) => {
      const twoMinutesAgo = Timestamp.fromMillis(Date.now() - 2 * 60 * 1000);
      await setDoc(doc(context.firestore(), 'rateLimits/bob'), { lastReportAt: twoMinutesAgo });
    });
    await assertSucceeds(fileReport(signedIn('bob'), 'bob', 'r1'));
  });

  test('a report without updating the rate limit is refused', async () => {
    const db = signedIn('bob');
    await assertFails(setDoc(doc(db, 'reports/r1'), { ...reportFields('bob'), createdAt: serverTimestamp() }));
  });

  test('the rate limit cannot be reset or set to an old time', async () => {
    const db = signedIn('bob');
    await assertSucceeds(fileReport(db, 'bob', 'r1'));
    await assertFails(deleteDoc(doc(db, 'rateLimits/bob')));
    await assertFails(setDoc(doc(db, 'rateLimits/bob'), { lastReportAt: Timestamp.fromMillis(0) }));
  });
});

describe('field validation', () => {
  test('wrong types are refused', async () => {
    const db = signedIn('bob');
    await assertFails(fileReport(db, 'bob', 'r1', { latitude: '47.02' }));
    await assertFails(fileReport(db, 'bob', 'r2', { hasPhoto: 'yes' }));
    await assertFails(fileReport(db, 'bob', 'r3', { description: 42 }));
  });

  test('an unknown category or coordinates off the map are refused', async () => {
    const db = signedIn('bob');
    await assertFails(fileReport(db, 'bob', 'r1', { category: 'graffiti' }));
    await assertFails(fileReport(db, 'bob', 'r2', { latitude: 91 }));
    await assertFails(fileReport(db, 'bob', 'r3', { longitude: -181 }));
  });

  test('a description of 2000 characters is allowed, 2001 is refused', async () => {
    await assertSucceeds(fileReport(signedIn('bob'), 'bob', 'r1', { description: 'a'.repeat(2000) }));
    await assertFails(fileReport(signedIn('carol'), 'carol', 'r2', { description: 'a'.repeat(2001) }));
  });

  test('an empty description is refused', async () => {
    await assertFails(fileReport(signedIn('bob'), 'bob', 'r1', { description: '' }));
  });

  test('an address over 300 characters is refused', async () => {
    await assertSucceeds(fileReport(signedIn('bob'), 'bob', 'r1', { address: 'Strada Ștefan cel Mare 1' }));
    await assertFails(fileReport(signedIn('carol'), 'carol', 'r2', { address: 'a'.repeat(301) }));
  });

  test('extra or staff-only fields are refused', async () => {
    const db = signedIn('bob');
    await assertFails(fileReport(db, 'bob', 'r1', { priority: 'high' }));
    await assertFails(fileReport(db, 'bob', 'r2', { staffNote: 'Fixed' }));
  });

  test('a creation date from the phone is refused', async () => {
    await assertFails(fileReport(signedIn('bob'), 'bob', 'r1', { createdAt: Timestamp.fromMillis(0) }));
  });
});

describe('changing and deleting reports', () => {
  test('staff can change the status and note of any report', async () => {
    await assertSucceeds(updateDoc(doc(signedIn('staff'), 'reports/alice-report'), {
      status: 'inProgress',
      staffNote: 'Crew scheduled for Monday',
    }));
  });

  test('staff cannot set an unknown status or an oversized note', async () => {
    const db = signedIn('staff');
    await assertFails(updateDoc(doc(db, 'reports/alice-report'), { status: 'closed' }));
    await assertFails(updateDoc(doc(db, 'reports/alice-report'), { staffNote: 'a'.repeat(1001) }));
  });

  test('staff cannot rewrite what the citizen reported', async () => {
    await assertFails(updateDoc(doc(signedIn('staff'), 'reports/alice-report'), { description: 'Nothing here' }));
  });

  test('a citizen cannot change the status, even of their own report', async () => {
    await assertFails(updateDoc(doc(signedIn('alice'), 'reports/alice-report'), { status: 'resolved' }));
    await assertFails(updateDoc(doc(signedIn('bob'), 'reports/alice-report'), { status: 'resolved' }));
  });

  test('the reporter can fix the description while the report is still reported', async () => {
    await assertSucceeds(updateDoc(doc(signedIn('alice'), 'reports/alice-report'), { description: 'Two potholes' }));
  });

  test('the reporter cannot edit once staff has started work', async () => {
    await env.withSecurityRulesDisabled(async (context) => {
      await updateDoc(doc(context.firestore(), 'reports/alice-report'), { status: 'inProgress' });
    });
    await assertFails(updateDoc(doc(signedIn('alice'), 'reports/alice-report'), { description: 'Two potholes' }));
  });

  test('a user cannot edit someone else\'s report', async () => {
    await assertFails(updateDoc(doc(signedIn('bob'), 'reports/alice-report'), { description: 'Spam' }));
  });

  test('a user cannot delete someone else\'s report', async () => {
    await assertFails(deleteDoc(doc(signedIn('bob'), 'reports/alice-report')));
  });

  test('the reporter and staff can delete a report', async () => {
    await assertSucceeds(deleteDoc(doc(signedIn('alice'), 'reports/alice-report')));
    await env.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'reports/alice-report'), { ...reportFields('alice'), createdAt: Timestamp.now() });
    });
    await assertSucceeds(deleteDoc(doc(signedIn('staff'), 'reports/alice-report')));
  });
});

describe('upvotes', () => {
  test('a user can add and remove their own upvote', async () => {
    const report = doc(signedIn('bob'), 'reports/alice-report');
    await assertSucceeds(updateDoc(report, { upvoterIds: arrayUnion('bob') }));
    await assertSucceeds(updateDoc(report, { upvoterIds: arrayRemove('bob') }));
  });

  test('a user cannot upvote for someone else', async () => {
    await assertFails(updateDoc(doc(signedIn('bob'), 'reports/alice-report'), { upvoterIds: arrayUnion('carol') }));
  });

  test('the reporter cannot upvote their own report', async () => {
    await assertFails(updateDoc(doc(signedIn('alice'), 'reports/alice-report'), { upvoterIds: arrayUnion('alice') }));
  });
});

describe('photos', () => {
  function fileWithPhoto(db, uid, id, bytes) {
    const batch = writeBatch(db);
    batch.set(doc(db, 'reports', id), { ...reportFields(uid, { hasPhoto: true }), createdAt: serverTimestamp() });
    batch.set(doc(db, 'rateLimits', uid), { lastReportAt: serverTimestamp() }, { merge: true });
    batch.set(doc(db, 'reportPhotos', id), { data: bytes });
    return batch.commit();
  }

  test('a photo under 900 KB is allowed with a new report', async () => {
    await assertSucceeds(fileWithPhoto(signedIn('bob'), 'bob', 'r1', Bytes.fromUint8Array(new Uint8Array(1000))));
  });

  test('a photo of 900 KB or more is refused', async () => {
    await assertFails(fileWithPhoto(signedIn('bob'), 'bob', 'r1', Bytes.fromUint8Array(new Uint8Array(900 * 1024))));
  });

  test('a photo cannot be added to a report filed earlier', async () => {
    const db = signedIn('alice');
    await assertFails(setDoc(doc(db, 'reportPhotos/alice-report'), { data: Bytes.fromUint8Array(new Uint8Array(10)) }));
  });
});

describe('report lists', () => {
  test('a list of up to 500 reports is allowed', async () => {
    await assertSucceeds(getDocs(query(collection(signedIn('bob'), 'reports'), limit(500))));
  });

  test('a list larger than 500, or without a limit, is refused', async () => {
    const db = signedIn('bob');
    await assertFails(getDocs(query(collection(db, 'reports'), limit(501))));
    await assertFails(getDocs(collection(db, 'reports')));
  });

  test('a user can always list all of their own reports', async () => {
    const db = signedIn('alice');
    await assertSucceeds(getDocs(query(collection(db, 'reports'), where('reporterId', '==', 'alice'))));
  });

  test('a signed-out visitor cannot read reports', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDocs(query(collection(db, 'reports'), limit(10))));
  });
});
