import assert from 'node:assert/strict';
import {before, test} from 'node:test';

// Both endpoints are loopback-only and target a demo project.
const project = 'demo-suleats';
const database = `projects/${project}/databases/(default)`;
const firestore = `http://127.0.0.1:8080/v1/${database}/documents`;
const auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1';
const catalogFood = 'foods/phase2-meal';
const catalogEatery = 'carinderias/phase2-eatery';
let student;
let otherStudent;
let administrator;

function fields(values) {
  return Object.fromEntries(Object.entries(values).map(([key, value]) => [
    key,
    Array.isArray(value) ? {arrayValue: {values: value.map((item) => ({stringValue: item}))}}
      : typeof value === 'boolean' ? {booleanValue: value}
      : typeof value === 'string' ? {stringValue: value} : Number.isInteger(value)
      ? {integerValue: String(value)} : {doubleValue: value},
  ]));
}

async function request(url, {method = 'GET', token, body} = {}) {
  const response = await fetch(url, {
    method,
    headers: {
      ...(token ? {Authorization: `Bearer ${token}`} : {}),
      ...(body ? {'Content-Type': 'application/json'} : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  return {status: response.status, data: await response.json()};
}

async function signUp(email) {
  const reply = await request(`${auth}/accounts:signUp?key=demo-suleats`, {
    method: 'POST',
    body: {email, password: 'local-emulator-test', returnSecureToken: true},
  });
  assert.equal(reply.status, 200, JSON.stringify(reply.data));
  return reply.data;
}

function put(path, values, token) {
  return request(`${firestore}/${path}`, {method: 'PATCH', token, body: {fields: fields(values)}});
}

function get(path, token) {
  return request(`${firestore}/${path}`, {token});
}

function create(path, values, token) {
  return commit(token, createWrite(path, values, 'createdAt'));
}

const document = (path) => `${database}/documents/${path}`;

function createWrite(path, values, timestamp) {
  return {
    update: {name: document(path), fields: fields(values)},
    currentDocument: {exists: false},
    ...(timestamp ? {updateTransforms: [{fieldPath: timestamp, setToServerValue: 'REQUEST_TIME'}]} : {}),
  };
}

function updateWrite(path, values, timestamp, removed = []) {
  return {
    update: {name: document(path), fields: fields(values)},
    updateMask: {fieldPaths: [...Object.keys(values), ...removed]},
    ...(timestamp ? {updateTransforms: [{fieldPath: timestamp, setToServerValue: 'REQUEST_TIME'}]} : {}),
  };
}

function commit(token, ...writes) {
  return request(`${firestore}:commit`, {method: 'POST', token, body: {writes}});
}

const legacyFields = {
  author: 'Same Display Name', area: 'Dapitan', tag: 'Sulit Find', body: 'Fixture',
};

before(async () => {
  student = await signUp('phase2-student@example.test');
  otherStudent = await signUp('phase2-other@example.test');
  const adminEmail = 'phase5-admin@example.test';
  const adminAccount = await signUp(adminEmail);
  const claim = await request(`${auth}/accounts:update?key=demo-suleats`, {
    method: 'POST', token: 'owner', body: {
      localId: adminAccount.localId, customAttributes: JSON.stringify({admin: true}),
    },
  });
  assert.equal(claim.status, 200, JSON.stringify(claim.data));
  const signIn = await request(`${auth}/accounts:signInWithPassword?key=demo-suleats`, {
    method: 'POST', body: {email: adminEmail, password: 'local-emulator-test', returnSecureToken: true},
  });
  assert.equal(signIn.status, 200, JSON.stringify(signIn.data));
  administrator = signIn.data;
  assert.equal(JSON.parse(Buffer.from(administrator.idToken.split('.')[1], 'base64url')).admin, true);
  // The emulator's owner token is used exclusively for local fixture creation.
  assert.equal((await put(catalogFood, {price: 75, carinderiaName: 'Fixture Eatery'}, 'owner')).status, 200);
  assert.equal((await put(catalogEatery, {name: 'Fixture Eatery'}, 'owner')).status, 200);
  assert.equal((await put('foods/other-meal', {carinderiaId: 'different-eatery', carinderiaName: 'Fixture Eatery'}, 'owner')).status, 200);
  assert.equal((await create('community_posts/legacy', legacyFields, 'owner')).status, 200);
});

const priceFoodId = 'verification-meal';
const priceFood = `foods/${priceFoodId}`;
const pricePost = (suffix) => `community_posts/verified-price:${suffix}`;
const approvalLink = (suffix) => `price_publication_links/verified-price:${suffix}`;

test('guests can browse the catalog and private Community data stays closed', async () => {
  for (const path of ['foods', 'carinderias', catalogFood, catalogEatery]) {
    assert.equal((await get(path)).status, 200);
  }
  for (const path of ['community_posts', 'community_posts/legacy',
    'community_posts/legacy/comments', `community_posts/legacy/helpful_votes/${student.localId}`,
    `active_reviews/review:${student.localId}:meal:phase2-meal`, 'reports', 'price_updates',
    approvalLink('private'), `users/${student.localId}`]) {
    assert.equal((await get(path)).status, 403);
  }
});

test('profile supports registration and preference merges with immutable protected fields', async () => {
  const path = `users/${student.localId}`;
  const registration = {name: 'Student', email: 'phase2-student@example.test'};
  assert.equal((await create(path, registration, otherStudent.idToken)).status, 403);
  assert.equal((await create(path, {...registration, admin: true}, student.idToken)).status, 403);
  assert.equal((await create(path, registration, student.idToken)).status, 200);
  assert.equal((await get(path, student.idToken)).status, 200);
  assert.equal((await get(path, otherStudent.idToken)).status, 403);
  const preferences = {name: 'Updated student', defaultArea: 'UST Area', defaultBudget: 100,
    noPorkDefault: true, vegDefault: false, photoURL: 'https://example.test/image'};
  assert.equal((await commit(student.idToken, updateWrite(path, preferences, 'photoUpdatedAt'))).status, 200);
  assert.equal((await commit(otherStudent.idToken, updateWrite(path, preferences))).status, 403);
  for (const field of ['email', 'createdAt', 'admin', 'role', 'userId']) {
    assert.equal((await commit(student.idToken, updateWrite(path, {[field]: 'changed'}))).status, 403);
  }
  assert.equal((await commit(student.idToken, updateWrite(path, {}, undefined, ['email']))).status, 403);
  assert.equal((await commit(student.idToken, {delete: document(path)})).status, 403);
  assert.equal((await commit(otherStudent.idToken, createWrite(`users/${otherStudent.localId}`, {defaultBudget: 75}))).status, 200);
});

test('authorized catalog creation requires a positive whole-peso initial food price', async () => {
  const path = 'foods/initial-price-audit';
  for (const values of [{}, {price: 0}, {price: -1}, {price: 75.5},
    {price: '75'}, {price: 75, lastPriceUpdateId: 'forged'}]) {
    assert.equal((await commit(administrator.idToken, createWrite(path, values))).status, 403);
  }
  assert.equal((await commit(student.idToken, createWrite(path, {price: 75}))).status, 403);
  assert.equal((await commit(administrator.idToken, createWrite(path, {price: 75}))).status, 200);
  assert.equal((await commit(administrator.idToken, updateWrite(path, {name: 'New display name'}))).status, 200);
  assert.equal((await commit(administrator.idToken, updateWrite(path, {price: 80}))).status, 403);
  assert.equal((await commit(administrator.idToken, {delete: document(path)})).status, 403);
});

async function submitVerification(id, proposedPrice, basePrice = 75) {
  return create(`price_updates/${id}`, {
    ...validProposal(), foodId: priceFoodId, foodName: 'Verification Meal',
    carinderiaName: 'Fixture Eatery', basePrice, proposedPrice,
  }, student.idToken);
}

function approvalWrites(id, suffix, proposedPrice, reviewer = administrator, basePrice = 75) {
  const publicId = `verified-price:${suffix}`;
  return [
    updateWrite(`price_updates/${id}`, {
      status: 'approved', reviewedBy: reviewer.localId, verificationMethod: 'Checked posted menu',
      reviewNotes: 'Private evidence details', publicPostId: publicId,
    }, 'reviewedAt'),
    updateWrite(priceFood, {price: proposedPrice, lastPriceUpdateId: publicId}),
    createWrite(approvalLink(suffix), {proposalId: id}),
    createWrite(pricePost(suffix), {
      author: 'SulEats', tag: 'Price Update', type: 'verified_price_update',
      foodId: priceFoodId, foodName: 'Verification Meal', carinderiaId: 'phase2-eatery',
      carinderiaName: 'Fixture Eatery', previousPrice: basePrice, updatedPrice: proposedPrice,
      verificationStatus: 'verified',
    }, 'createdAt'),
  ];
}

function rejection(id, reviewer = administrator, reason = 'Menu did not match the proposal') {
  return updateWrite(`price_updates/${id}`, {
    status: 'rejected', reviewedBy: reviewer.localId, rejectionReason: reason,
  }, 'reviewedAt');
}

test('only a complete administrator approval can publish and update a catalog price', async () => {
  assert.equal((await put(priceFood, {price: 75, name: 'Verification Meal', carinderiaName: 'Fixture Eatery'}, 'owner')).status, 200);
  assert.equal((await submitVerification('first-approval', 85)).status, 200);
  assert.equal((await commit(student.idToken, ...approvalWrites('first-approval', 'unauthorized', 85, student))).status, 403);
  assert.equal((await commit(student.idToken, rejection('first-approval', student))).status, 403);
  assert.equal((await commit(administrator.idToken, updateWrite(priceFood, {price: 85}))).status, 403);
  const writes = approvalWrites('first-approval', 'first', 85);
  for (const omitted of writes.keys()) {
    assert.equal((await commit(administrator.idToken, ...writes.filter((_, index) => index !== omitted))).status, 403);
  }
  assert.equal((await get(priceFood, student.idToken)).data.fields.price.integerValue, '75');
  assert.equal((await get(pricePost('first'), student.idToken)).status, 404);
  const forged = structuredClone(writes);
  forged[3].update.fields.submittedBy = {stringValue: student.localId};
  assert.equal((await commit(administrator.idToken, ...forged)).status, 403);
  const wrongName = structuredClone(writes);
  wrongName[3].update.fields.foodName = {stringValue: 'Impersonated meal'};
  assert.equal((await commit(administrator.idToken, ...wrongName)).status, 403);

  const approved = await commit(administrator.idToken, ...writes);
  assert.equal(approved.status, 200, JSON.stringify(approved.data));
  assert.equal((await get(priceFood, student.idToken)).data.fields.price.integerValue, '85');
  const proposal = (await get('price_updates/first-approval', student.idToken)).data.fields;
  assert.equal(proposal.status.stringValue, 'approved');
  assert.equal(proposal.reviewedBy.stringValue, administrator.localId);
  assert.equal(proposal.reviewNotes.stringValue, 'Private evidence details');
  assert.ok(proposal.reviewedAt.timestampValue);
  assert.equal(proposal.publicPostId.stringValue, 'verified-price:first');
  assert.equal((await get('price_updates/first-approval', otherStudent.idToken)).status, 403);
  assert.equal((await get(approvalLink('first'), student.idToken)).status, 403);
  assert.equal((await get(pricePost('first'))).status, 403);
  const published = (await get(pricePost('first'), otherStudent.idToken)).data.fields;
  assert.deepEqual(Object.keys(published).sort(), Object.keys(writes[3].update.fields).concat('createdAt').sort());
  assert.equal(published.author.stringValue, 'SulEats');
  assert.equal(published.updatedPrice.integerValue, '85');
  assert.equal((await commit(administrator.idToken, ...approvalWrites('first-approval', 'duplicate', 85))).status, 403);
  assert.equal((await get(pricePost('duplicate'), student.idToken)).status, 404);
  assert.equal((await commit(administrator.idToken, updateWrite(pricePost('first'), {author: 'Someone else'}, 'updatedAt'))).status, 403);
  assert.equal((await request(`${firestore}/${pricePost('first')}`, {method: 'DELETE', token: student.idToken})).status, 403);
  const publicPost = pricePost('first');
  const vote = `${publicPost}/helpful_votes/${otherStudent.localId}`;
  assert.equal((await commit(otherStudent.idToken,
    updateWrite(publicPost, {helpfulCount: 1}),
    createWrite(vote, {}, 'createdAt'),
  )).status, 200);
  assert.equal((await create(`${publicPost}/comments/feedback`, {
    userId: otherStudent.localId, author: 'Student', body: 'Thanks for the update!',
  }, otherStudent.idToken)).status, 200);
});

test('competing approvals detect stale prices and a rejection publishes nothing', async () => {
  assert.equal((await submitVerification('competing-first', 90, 85)).status, 200);
  assert.equal((await submitVerification('competing-second', 95, 85)).status, 200);
  const results = await Promise.all([
    commit(administrator.idToken, ...approvalWrites('competing-first', 'winnerA', 90, administrator, 85)),
    commit(administrator.idToken, ...approvalWrites('competing-second', 'winnerB', 95, administrator, 85)),
  ]);
  assert.equal(results.filter((result) => result.status === 200).length, 1, JSON.stringify(results));
  const first = results[0].status === 200;
  const loser = first ? 'competing-second' : 'competing-first';
  const unapprovedPrice = first ? 95 : 90;
  const winningPrice = first ? 90 : 95;
  assert.equal((await get(`price_updates/${loser}`, student.idToken)).data.fields.status.stringValue, 'pending');
  assert.equal((await commit(administrator.idToken, ...approvalWrites(loser, 'stale', unapprovedPrice, administrator, 85))).status, 403);
  assert.equal((await commit(administrator.idToken, rejection(loser, administrator, ' '))).status, 403);
  const rejected = await commit(administrator.idToken, rejection(loser));
  assert.equal(rejected.status, 200, JSON.stringify(rejected.data));
  const state = (await get(`price_updates/${loser}`, student.idToken)).data.fields;
  assert.equal(state.status.stringValue, 'rejected');
  assert.ok(state.rejectionReason.stringValue);
  assert.equal(state.publicPostId, undefined);
  assert.equal((await get(priceFood, student.idToken)).data.fields.price.integerValue, String(winningPrice));
  assert.equal((await get(pricePost('stale'), student.idToken)).status, 404);
  assert.equal((await commit(administrator.idToken, ...approvalWrites(loser, 'rejected', unapprovedPrice, administrator, 85))).status, 403);
});

test('an administrator cannot approve or reject their own price proposal', async () => {
  const accepted = Number((await get(priceFood)).data.fields.price.integerValue);
  const proposed = accepted + 5;
  const proposal = 'price_updates/admin-own-submission';
  assert.equal((await create(proposal, {
    ...validProposal(), submittedBy: administrator.localId, foodId: priceFoodId,
    basePrice: accepted, proposedPrice: proposed,
  }, administrator.idToken)).status, 200);
  assert.equal((await commit(administrator.idToken, rejection('admin-own-submission'))).status, 403);
  assert.equal((await commit(administrator.idToken,
    ...approvalWrites('admin-own-submission', 'selfApproval', proposed, administrator, accepted),
  )).status, 403);
  assert.equal((await get(proposal, administrator.idToken)).data.fields.status.stringValue, 'pending');
  assert.equal((await get(priceFood)).data.fields.price.integerValue, String(accepted));
  assert.equal((await get(pricePost('selfApproval'), student.idToken)).status, 404);
});

test('authenticated posts store the caller UID and a server timestamp', async () => {
  const post = {...legacyFields, userId: student.localId};
  const result = await create('community_posts/member-post', post, student.idToken);
  assert.equal(result.status, 200, JSON.stringify(result.data));
  const stored = await get('community_posts/member-post', otherStudent.idToken);
  assert.equal(stored.status, 200);
  assert.equal(stored.data.fields.userId.stringValue, student.localId);
  assert.ok(stored.data.fields.createdAt.timestampValue);

  assert.equal((await create('community_posts/no-auth', post)).status, 403);
  assert.equal((await create('community_posts/missing-owner', legacyFields, student.idToken)).status, 403);
  assert.equal((await create('community_posts/forged-owner', post, otherStudent.idToken)).status, 403);
});

test('legacy posts are readable and remain unowned', async () => {
  const reply = await get('community_posts/legacy', student.idToken);
  assert.equal(reply.status, 200);
  assert.equal(reply.data.fields.author.stringValue, legacyFields.author);
  assert.equal(reply.data.fields.userId, undefined);
  assert.equal((await put('community_posts/legacy', {
    ...legacyFields, userId: student.localId,
  }, student.idToken)).status, 403);
});

function validProposal() {
  return {
    foodId: 'phase2-meal', submittedBy: student.localId,
    basePrice: 75, proposedPrice: 85, status: 'pending',
  };
}

test('pending proposal is private and leaves the catalog and feed unchanged', async () => {
  const path = 'price_updates/valid';
  const proposal = {...validProposal(), carinderiaId: 'phase2-eatery'};
  const result = await create(path, proposal, student.idToken);
  assert.equal(result.status, 200, JSON.stringify(result.data));
  assert.equal((await create('price_updates/no-eatery', validProposal(), student.idToken)).status, 200);

  const stored = await get(path, student.idToken);
  assert.equal(stored.status, 200);
  assert.equal(stored.data.fields.status.stringValue, 'pending');
  assert.equal(stored.data.fields.proposedPrice.integerValue, '85');
  assert.ok(stored.data.fields.createdAt.timestampValue);
  assert.equal((await get(path, otherStudent.idToken)).status, 403);
  assert.equal((await get(path)).status, 403);
  assert.equal((await get(catalogFood, student.idToken)).data.fields.price.integerValue, '75');
  assert.equal((await get('community_posts/valid', student.idToken)).status, 404);
  assert.equal((await put(path, {...proposal, status: 'approved'}, student.idToken)).status, 403);
});

test('rejects invalid, unchanged, stale, missing and forged submissions', async () => {
  const invalid = {
    zero: {proposedPrice: 0},
    negative: {proposedPrice: -1},
    decimal: {proposedPrice: 85.5},
    string: {proposedPrice: '85'},
    unchanged: {proposedPrice: 75},
    stale: {basePrice: 70},
    missingFood: {foodId: 'missing'},
    missingEatery: {carinderiaId: 'missing'},
    forgedUid: {submittedBy: otherStudent.localId},
    approved: {status: 'approved'},
    decisionField: {decidedBy: student.localId},
  };
  for (const [name, changes] of Object.entries(invalid)) {
    const result = await create(`price_updates/${name}`, {...validProposal(), ...changes}, student.idToken);
    assert.equal(result.status, 403, `${name}: ${JSON.stringify(result.data)}`);
  }
  assert.equal((await create('price_updates/no-auth', validProposal())).status, 403);
});

test('ordinary users cannot create, update or delete official catalog records', async () => {
  const token = student.idToken;
  for (const [path, values] of [[catalogFood, {price: 90}], [catalogEatery, {name: 'Changed'}]]) {
    assert.equal((await put(path, values, token)).status, 403);
    assert.equal((await put(`${path}-new`, values, token)).status, 403);
    assert.equal((await request(`${firestore}/${path}`, {method: 'DELETE', token})).status, 403);
  }
});

function reviewFields(user = student) {
  return {
    userId: user.localId, author: 'Student', area: 'Fixture Eatery', tag: 'Review',
    type: 'review', carinderiaId: 'phase2-eatery', rating: 5,
    reviewTags: ['Masarap'], body: '',
  };
}

const slotKey = (user, values) => `review:${user.localId}:${values.foodId ? `meal:${values.foodId}` : `eatery:${values.carinderiaId ?? 'phase2-eatery'}`}`;
const instancePath = (suffix) => `community_posts/review-instance:${suffix}`;

function reviewWrites(suffix, user, changes = {}) {
  const slotId = slotKey(user, changes);
  return [
    createWrite(instancePath(suffix), {...reviewFields(user), reviewSlotId: slotId, ...changes}, 'createdAt'),
    createWrite(`active_reviews/${slotId}`, {userId: user.localId, postId: `review-instance:${suffix}`}),
  ];
}

const createReview = (suffix, user, changes) => commit(user.idToken, ...reviewWrites(suffix, user, changes));
const tombstoneReview = (post) => updateWrite(post, {body: ''}, 'deletedAt', ['rating', 'reviewTags', 'imageUrl', 'proposedPrice']);
const releaseSlot = (user, values = {}) => ({delete: document(`active_reviews/${slotKey(user, values)}`)});

test('one active review per author and target, including concurrent first submissions', async () => {
  assert.equal((await create(instancePath('forgedLegacy'), {
    ...legacyFields, userId: otherStudent.localId,
  }, otherStudent.idToken)).status, 403);
  const results = await Promise.all([
    createReview('eateryFirst', student),
    createReview('eaterySecond', student, {rating: 1}),
  ]);
  assert.equal(results.filter((result) => result.status === 200).length, 1, JSON.stringify(results));
  const eateryReview = instancePath(results[0].status === 200 ? 'eateryFirst' : 'eaterySecond');
  const stored = await get(eateryReview, student.idToken);
  assert.equal(stored.data.fields.rating.integerValue, results[0].status === 200 ? '5' : '1');
  assert.ok(stored.data.fields.createdAt.timestampValue);
  assert.equal((await commit(student.idToken, updateWrite(eateryReview, {userId: otherStudent.localId}, 'updatedAt'))).status, 403);
  assert.equal((await request(`${firestore}/${eateryReview}`, {method: 'DELETE', token: student.idToken})).status, 403);
  assert.equal((await get(`active_reviews/${slotKey(student, {})}`, otherStudent.idToken)).status, 403);
  assert.equal((await createReview('duplicate', student)).status, 403);

  assert.equal((await createReview('mealFirst', student, {foodId: 'phase2-meal'})).status, 200);
  assert.equal((await createReview('otherEateryFirst', otherStudent)).status, 200);
});

test('review rules reject guests, forged authors, invalid fields, and mismatched meals', async () => {
  const candidate = reviewWrites('candidate', otherStudent, {foodId: 'phase2-meal'});
  assert.equal((await commit(undefined, ...candidate)).status, 403);
  assert.equal((await commit(otherStudent.idToken, candidate[0])).status, 403);
  assert.equal((await commit(otherStudent.idToken, candidate[1])).status, 403);
  for (const [index, changes] of [
    {userId: student.localId}, {rating: 0}, {rating: 6}, {rating: 4.5},
    {reviewTags: ['Unsupported']}, {reviewTags: ['Masarap', 'Masarap']},
    {area: 'Wrong eatery'}, {carinderiaId: 'missing-eatery'}, {body: 'x'.repeat(1001)},
    {reviewSlotId: slotKey(student, {})},
  ].entries()) {
    assert.equal((await createReview(`invalid${index}`, otherStudent, {foodId: 'phase2-meal', ...changes})).status, 403);
  }
  assert.equal((await createReview('wrongMeal', student, {foodId: 'other-meal'})).status, 403);
});

test('helpful count is paired with one private vote per UID', async () => {
  const post = 'community_posts/vote-test';
  await create(post, {...legacyFields, userId: student.localId}, student.idToken);
  const ownVote = `${post}/helpful_votes/${otherStudent.localId}`;
  const voteWrite = {
    update: {name: document(ownVote), fields: {}},
    currentDocument: {exists: false},
    updateTransforms: [{fieldPath: 'createdAt', setToServerValue: 'REQUEST_TIME'}],
  };
  const countUp = updateWrite(post, {helpfulCount: 1});
  const selfVote = createWrite(`${post}/helpful_votes/${student.localId}`, {}, 'createdAt');
  assert.equal((await commit(student.idToken, countUp, selfVote)).status, 403);
  assert.equal((await get(`${post}/helpful_votes/${student.localId}`, student.idToken)).status, 404);
  assert.equal((await commit(otherStudent.idToken, countUp)).status, 403);
  assert.equal((await commit(otherStudent.idToken, voteWrite)).status, 403);
  assert.equal((await commit(student.idToken, countUp, voteWrite)).status, 403);
  assert.equal((await commit(otherStudent.idToken, updateWrite(post, {helpfulCount: 9}), voteWrite)).status, 403);
  const votes = await Promise.all([
    commit(otherStudent.idToken, countUp, voteWrite),
    commit(otherStudent.idToken, countUp, voteWrite),
  ]);
  assert.equal(votes.filter((vote) => vote.status === 200).length, 1, JSON.stringify(votes));
  assert.equal((await get(post, student.idToken)).data.fields.helpfulCount.integerValue, '1');
  assert.equal((await get(ownVote, student.idToken)).status, 403);
  assert.equal((await get(`${post}/helpful_votes`, otherStudent.idToken)).status, 403);
  assert.equal((await get(ownVote, otherStudent.idToken)).status, 200);

  const countDown = updateWrite(post, {helpfulCount: 0});
  assert.equal((await commit(otherStudent.idToken, {delete: document(ownVote)})).status, 403);
  const removal = await commit(otherStudent.idToken, countDown, {delete: document(ownVote)});
  assert.equal(removal.status, 200, JSON.stringify(removal.data));
  assert.equal((await get(post, student.idToken)).data.fields.helpfulCount.integerValue, '0');
  assert.equal((await get(ownVote, otherStudent.idToken)).status, 404);
  assert.equal((await commit(otherStudent.idToken, updateWrite(post, {helpfulCount: -1}), {delete: document(ownVote)})).status, 403);
});

test('only stored owners can edit or tombstone posts and comments', async () => {
  const post = instancePath('editTest');
  const target = {foodId: 'edit-test'};
  await put('foods/edit-test', {price: 75, carinderiaId: 'phase2-eatery'}, 'owner');
  assert.equal((await createReview('editTest', student, target)).status, 200);
  const edit = updateWrite(post, {body: 'Revised review', rating: 3, reviewTags: ['Clean place']}, 'updatedAt');
  assert.equal((await commit(otherStudent.idToken, edit)).status, 403);
  const edited = await commit(student.idToken, edit);
  assert.equal(edited.status, 200, JSON.stringify(edited.data));
  assert.equal((await get(post, student.idToken)).data.fields.rating.integerValue, '3');
  for (const changes of [{userId: otherStudent.localId}, {foodId: 'phase2-meal'}, {rating: 0}, {reviewSlotId: slotKey(otherStudent, target)}]) {
    assert.equal((await commit(student.idToken, updateWrite(post, changes, 'updatedAt'))).status, 403);
  }
  assert.equal((await commit(student.idToken, updateWrite('community_posts/legacy', {body: 'Claimed'}, 'updatedAt'))).status, 403);

  const comment = `${post}/comments/member-comment`;
  const commentFields = {userId: otherStudent.localId, author: 'Neighbor', body: 'Thanks for the review'};
  assert.equal((await create(comment, commentFields, student.idToken)).status, 403);
  assert.equal((await create(comment, commentFields)).status, 403);
  assert.equal((await create(comment, {...commentFields, body: '   '}, otherStudent.idToken)).status, 403);
  assert.equal((await create(comment, commentFields, otherStudent.idToken)).status, 200);
  assert.equal((await get(comment, student.idToken)).status, 200);
  const commentEdit = updateWrite(comment, {body: 'Updated comment'}, 'updatedAt');
  assert.equal((await commit(student.idToken, commentEdit)).status, 403);
  assert.equal((await commit(otherStudent.idToken, updateWrite(comment, {userId: student.localId}, 'updatedAt'))).status, 403);
  assert.equal((await commit(otherStudent.idToken, commentEdit)).status, 200);
  const commentDelete = updateWrite(comment, {body: ''}, 'deletedAt');
  assert.equal((await commit(student.idToken, commentDelete)).status, 403);
  assert.equal((await commit(otherStudent.idToken, commentDelete)).status, 200);
  assert.equal((await get(comment, student.idToken)).data.fields.body.stringValue, '');
  assert.equal((await commit(otherStudent.idToken, commentEdit)).status, 403);

  const postDelete = tombstoneReview(post);
  assert.equal((await commit(otherStudent.idToken, postDelete, releaseSlot(student, target))).status, 403);
  assert.equal((await commit(student.idToken, releaseSlot(student, target))).status, 403);
  assert.equal((await commit(student.idToken, postDelete)).status, 403);
  const deleted = await commit(student.idToken, postDelete, releaseSlot(student, target));
  assert.equal(deleted.status, 200, JSON.stringify(deleted.data));
  const tombstone = await get(post, student.idToken);
  assert.equal(tombstone.data.fields.body.stringValue, '');
  assert.equal(tombstone.data.fields.rating, undefined);
  assert.ok(tombstone.data.fields.deletedAt.timestampValue);
  assert.equal((await get(comment, otherStudent.idToken)).status, 403);
  assert.equal((await create(`${post}/comments/after-delete`, commentFields, otherStudent.idToken)).status, 403);
  assert.equal((await commit(student.idToken, edit)).status, 403);
});

test('replacement is a fresh record with isolated engagement and historical reports', async () => {
  const target = {foodId: 'lifecycle-meal'};
  const old = instancePath('originalLife');
  await put('foods/lifecycle-meal', {price: 75, carinderiaId: 'phase2-eatery'}, 'owner');
  assert.equal((await createReview('originalLife', student, {...target, body: 'Old text'})).status, 200);
  const initial = (await get(old, student.idToken)).data.fields.createdAt.timestampValue;
  const comment = {userId: otherStudent.localId, author: 'Neighbor', body: 'Old comment'};
  assert.equal((await create(`${old}/comments/original`, comment, otherStudent.idToken)).status, 200);
  const oldVote = `${old}/helpful_votes/${otherStudent.localId}`;
  assert.equal((await commit(otherStudent.idToken, updateWrite(old, {helpfulCount: 1}), createWrite(oldVote, {}, 'createdAt'))).status, 200);
  const report = 'reports/lifecycle-report';
  assert.equal((await create(report, {userId: otherStudent.localId, targetType: 'post', targetPath: old,
    reason: 'Incorrect information', status: 'pending'}, otherStudent.idToken)).status, 200);

  assert.equal((await commit(student.idToken, tombstoneReview(old), releaseSlot(student, target))).status, 200);
  const results = await Promise.all([
    createReview('replaceOne', student, {...target, body: 'Fresh one', rating: 2, reviewTags: ['Clean place']}),
    createReview('replaceTwo', student, {...target, body: 'Fresh two', rating: 4, reviewTags: ['Worth the price']}),
  ]);
  assert.equal(results.filter((result) => result.status === 200).length, 1, JSON.stringify(results));
  const first = results[0].status === 200;
  const replacement = instancePath(first ? 'replaceOne' : 'replaceTwo');
  const newFields = (await get(replacement, student.idToken)).data.fields;
  assert.equal(newFields.body.stringValue, first ? 'Fresh one' : 'Fresh two');
  assert.equal(newFields.rating.integerValue, first ? '2' : '4');
  assert.equal(newFields.reviewTags.arrayValue.values[0].stringValue, first ? 'Clean place' : 'Worth the price');
  assert.notEqual(newFields.createdAt.timestampValue, initial);
  assert.equal(newFields.helpfulCount, undefined);
  assert.equal(newFields.deletedAt, undefined);
  assert.equal((await get(`${replacement}/comments/original`, otherStudent.idToken)).status, 404);
  assert.equal((await get(`${replacement}/helpful_votes/${otherStudent.localId}`, otherStudent.idToken)).status, 404);
  assert.equal((await get(oldVote, otherStudent.idToken)).status, 403);
  assert.equal((await create(`${old}/comments/late`, comment, otherStudent.idToken)).status, 403);
  assert.equal((await commit(student.idToken, updateWrite(old, {helpfulCount: 2}), createWrite(`${old}/helpful_votes/${student.localId}`, {}, 'createdAt'))).status, 403);
  assert.equal((await get(report, otherStudent.idToken)).data.fields.targetPath.stringValue, old);
  assert.equal((await commit(student.idToken, tombstoneReview(old), releaseSlot(student, target))).status, 403);
  assert.equal((await commit(student.idToken, updateWrite(old, {body: 'Restore attempt'}, 'updatedAt', ['deletedAt']))).status, 403);
});

test('pre-slot active reviews remain editable, block duplicates and can be replaced after deletion', async () => {
  const target = {foodId: 'legacy-review-meal'};
  const legacy = `community_posts/${slotKey(student, target)}`;
  await put('foods/legacy-review-meal', {price: 75, carinderiaId: 'phase2-eatery'}, 'owner');
  assert.equal((await create(legacy, {...reviewFields(), ...target}, 'owner')).status, 200);
  assert.equal((await createReview('blockedByLegacy', student, target)).status, 403);
  assert.equal((await commit(student.idToken, updateWrite(legacy, {body: 'Legacy edit'}, 'updatedAt'))).status, 200);
  assert.equal((await commit(otherStudent.idToken, tombstoneReview(legacy))).status, 403);
  assert.equal((await commit(student.idToken, tombstoneReview(legacy))).status, 200);
  assert.equal((await createReview('legacyReplacement', student, target)).status, 200);
});

test('reports validate their target and stay private and pending', async () => {
  const post = 'community_posts/legacy';
  const comment = `${post}/comments/report-comment`;
  assert.equal((await create(comment, {userId: otherStudent.localId, author: 'Neighbor', body: 'A comment'}, otherStudent.idToken)).status, 200);
  const base = {userId: student.localId, targetType: 'post', targetPath: post, reason: 'Incorrect information', status: 'pending'};
  const report = 'reports/post-report';
  assert.equal((await create(report, base, otherStudent.idToken)).status, 403);
  assert.equal((await create(report, base)).status, 403);
  for (const [index, changes] of [
    {status: 'resolved'}, {reason: 'unknown'}, {targetPath: 'price_updates/valid'},
    {targetPath: 'community_posts/missing'}, {targetType: 'eatery'}, {details: 'x'.repeat(501)},
  ].entries()) {
    assert.equal((await create(`reports/invalid-${index}`, {...base, ...changes}, student.idToken)).status, 403);
  }
  const created = await create(report, base, student.idToken);
  assert.equal(created.status, 200, JSON.stringify(created.data));
  assert.equal((await get(report, student.idToken)).data.fields.status.stringValue, 'pending');
  assert.equal((await get(report, otherStudent.idToken)).status, 403);
  assert.equal((await commit(student.idToken, updateWrite(report, {status: 'resolved'}))).status, 403);
  for (const [targetType, targetPath] of [['comment', comment], ['food', catalogFood], ['eatery', catalogEatery]]) {
    const result = await create(`reports/${targetType}-report`, {...base, targetType, targetPath}, student.idToken);
    assert.equal(result.status, 200, JSON.stringify(result.data));
  }
  for (const [index, reason] of ['Incorrect information', 'Spam', 'Inappropriate content', 'Other'].entries()) {
    assert.equal((await create(`reports/ui-reason-${index}`, {...base, reason}, student.idToken)).status, 200);
  }
});

test('comment threads persist flat and reject invalid or foreign relationships', async () => {
  const post = 'community_posts/thread-integrity';
  const siblingPost = 'community_posts/thread-other-post';
  for (const path of [post, siblingPost]) {
    assert.equal((await create(path, {...legacyFields, userId: student.localId}, student.idToken)).status, 200);
  }
  const comment = (id) => `${post}/comments/${id}`;
  const root = {author: 'Student', userId: student.localId, body: 'Top-level comment'};
  const reply = {author: 'Neighbor', userId: otherStudent.localId, body: 'Reply', parentCommentId: 'root'};
  assert.equal((await create(comment('root'), root, student.idToken)).status, 200);
  assert.equal((await create(comment('other-root'), root, student.idToken)).status, 200);
  assert.equal((await create(`${siblingPost}/comments/foreign-root`, root, student.idToken)).status, 200);
  assert.equal((await create(comment('direct'), reply, otherStudent.idToken)).status, 200);
  assert.equal((await create(comment('flat'), {
    ...root, parentCommentId: 'root', replyToCommentId: 'direct',
  }, student.idToken)).status, 200);
  const stored = (await get(comment('flat'), otherStudent.idToken)).data.fields;
  assert.equal(stored.parentCommentId.stringValue, 'root');
  assert.equal(stored.replyToCommentId.stringValue, 'direct');
  assert.equal((await get(comment('root'), otherStudent.idToken)).data.fields.parentCommentId, undefined);

  for (const [i, changes] of [
    {parentCommentId: 'missing'}, {parentCommentId: 'foreign-root'},
    {parentCommentId: 'direct'}, {parentCommentId: 'invalid-3'},
    {replyToCommentId: 'other-root'}, {replyToCommentId: 'foreign-root'},
    {replyToCommentId: 'missing'}, {replyToCommentId: 'invalid-7'},
    {parentCommentId: 'root/extra'}, {userId: student.localId},
  ].entries()) {
    assert.equal((await create(comment(`invalid-${i}`), {...reply, ...changes}, otherStudent.idToken)).status, 403);
  }
  assert.equal((await create(comment('no-parent'), {...root, replyToCommentId: 'direct'}, student.idToken)).status, 403);
  assert.equal((await create(comment('guest'), reply)).status, 403);
  assert.equal((await commit(otherStudent.idToken, updateWrite(comment('direct'), {parentCommentId: 'other-root', body: 'Moved'}, 'updatedAt'))).status, 403);
  assert.equal((await commit(student.idToken, updateWrite(comment('flat'), {replyToCommentId: 'root', body: 'Retargeted'}, 'updatedAt'))).status, 403);
  assert.equal((await commit(student.idToken, updateWrite(comment('direct'), {body: 'Stolen'}, 'updatedAt'))).status, 403);
  assert.equal((await commit(otherStudent.idToken, updateWrite(comment('direct'), {body: 'Edited'}, 'updatedAt'))).status, 200);
});

test('reply and parent tombstones preserve other replies, counts and historical reports', async () => {
  const post = 'community_posts/thread-deletion';
  assert.equal((await create(post, {...legacyFields, userId: student.localId}, student.idToken)).status, 200);
  const comment = (id) => `${post}/comments/${id}`;
  const root = {author: 'Student', userId: student.localId, body: 'Original text'};
  const reply = {author: 'Neighbor', userId: otherStudent.localId, body: 'Neighbor reply', parentCommentId: 'root'};
  const followup = {...root, parentCommentId: 'root', replyToCommentId: 'first'};
  assert.equal((await create(comment('root'), root, student.idToken)).status, 200);
  assert.equal((await create(comment('first'), reply, otherStudent.idToken)).status, 200);
  assert.equal((await create(comment('second'), followup, student.idToken)).status, 200);
  const count = async () => {
    const snapshot = await get(`${post}/comments`, student.idToken);
    assert.equal(snapshot.status, 200);
    return snapshot.data.documents.filter(({fields}) => !fields.deletedAt).length;
  };
  assert.equal(await count(), 3);

  const report = 'reports/thread-historical-report';
  assert.equal((await create(report, {
    userId: student.localId, targetType: 'comment', targetPath: comment('first'),
    reason: 'Spam', status: 'pending',
  }, student.idToken)).status, 200);
  const tombstone = (id) => updateWrite(comment(id), {body: ''}, 'deletedAt');
  assert.equal((await commit(student.idToken, tombstone('first'))).status, 403);
  assert.equal((await commit(otherStudent.idToken, tombstone('first'),
    createWrite(comment('racing-reply'), {...reply, replyToCommentId: 'first'}, 'createdAt'),
  )).status, 403);
  assert.equal((await commit(otherStudent.idToken, tombstone('first'))).status, 200);
  assert.equal(await count(), 2);
  assert.equal((await create(comment('to-deleted'), followup, student.idToken)).status, 403);
  assert.equal((await get(report, otherStudent.idToken)).status, 403);
  assert.equal((await get(report, student.idToken)).data.fields.targetPath.stringValue, comment('first'));
  assert.equal((await commit(student.idToken, tombstone('root'),
    createWrite(comment('racing-parent'), {...root, parentCommentId: 'root'}, 'createdAt'),
  )).status, 403);
  assert.equal((await commit(student.idToken, tombstone('root'))).status, 200);
  assert.equal(await count(), 1);
  assert.equal((await get(comment('root'), otherStudent.idToken)).data.fields.body.stringValue, '');
  assert.equal((await get(comment('second'), otherStudent.idToken)).data.fields.parentCommentId.stringValue, 'root');
  assert.equal((await create(comment('closed-thread'), {...reply, replyToCommentId: 'second'}, otherStudent.idToken)).status, 403);
  assert.equal((await commit(student.idToken, updateWrite(post, {commentCount: 99}))).status, 403);
});
