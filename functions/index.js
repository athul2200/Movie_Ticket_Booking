'use strict';

const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { HttpsError, onCall } = require('firebase-functions/v2/https');

initializeApp();

const PROJECT_ID = 'movix-294da';
const THEATERS = new Set(['Kairali', 'Nila']);

/**
 * Adds the generic Postgres role claim required by Supabase to an already
 * authenticated Movix user. Privileged Movix claims are only accepted when
 * already provisioned by the Admin SDK and are checked against Firestore.
 */
exports.ensureSupabaseAccessClaims = onCall(
  { region: 'us-central1' },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError('unauthenticated', 'Sign in is required.');
    }

    const uid = request.auth.uid;
    const profileSnapshot = await getFirestore().collection('users').doc(uid).get();
    const profile = profileSnapshot.data();
    if (!profileSnapshot.exists || !profile || profile.isActive !== true) {
      throw new HttpsError('permission-denied', 'The Movix profile is not active.');
    }

    const userRecord = await getAuth().getUser(uid);
    const claims = userRecord.customClaims ?? {};
    const profileRole = profile.role;

    if (profileRole === 'user') {
      if (claims.movixRole && claims.movixRole !== 'user') {
        throw new HttpsError('permission-denied', 'Role claims do not match the profile.');
      }
      claims.movixRole = 'user';
      delete claims.theaterId;
    } else if (profileRole === 'admin') {
      if (claims.movixRole !== 'admin') {
        throw new HttpsError('permission-denied', 'Admin access is not provisioned.');
      }
      delete claims.theaterId;
    } else if (profileRole === 'owner') {
      const theaterId = profile.assignedTheater;
      if (claims.movixRole !== 'owner' ||
          !THEATERS.has(theaterId) ||
          claims.theaterId !== theaterId) {
        throw new HttpsError('permission-denied', 'Owner access is not provisioned.');
      }
      const owner = await getFirestore().collection('theaterOwners').doc(theaterId).get();
      if (!owner.exists || owner.get('uid') !== uid) {
        throw new HttpsError('permission-denied', 'The theater assignment is invalid.');
      }
    } else {
      throw new HttpsError('permission-denied', 'The Movix profile role is invalid.');
    }

    // Preserve trusted Movix role/theater claims; `role` is the separate
    // Postgres API role Supabase requires for authenticated Data API access.
    claims.role = 'authenticated';
    claims.movixActive = true;
    await getAuth().setCustomUserClaims(uid, claims);
    return { ok: true, projectId: PROJECT_ID };
  },
);
