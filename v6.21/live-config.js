// Where the two browsers pass messages to each other.
//
// The same database the mid-fi round used — a Firebase Realtime Database, which
// holds a little data and tells anyone listening the moment it changes. Rooms are
// separate, so a hi-fi session and an old mid-fi one cannot hear each other.
//
// Leave this blank and a shared session only works between two tabs of the same
// browser on one machine — enough to try it out, useless for a real participant.
// Setup instructions are in ../live-participant-testing/LIVE-SESSION.md.
window.LIVE_DATABASE_URL = 'https://cognitive-researcher-test-default-rtdb.firebaseio.com';
