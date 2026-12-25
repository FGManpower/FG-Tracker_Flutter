/* FG-Tracker Web Push Service Worker
 * Populate firebaseConfig from Firebase Console -> Project Settings -> Web App
 * before deploying Web Push notifications.
 */
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging-compat.js');

const firebaseConfig = {
  // apiKey: "...",
  // authDomain: "...",
  // projectId: "...",
  // storageBucket: "...",
  // messagingSenderId: "...",
  // appId: "...",
};

if (firebaseConfig.apiKey) {
  firebase.initializeApp(firebaseConfig);
  const messaging = firebase.messaging();

  messaging.onBackgroundMessage((payload) => {
    const title = payload?.notification?.title || payload?.data?.title || 'FG-Tracker';
    const body = payload?.notification?.body || payload?.data?.body || '';
    return self.registration.showNotification(title, {
      body,
      icon: '/icons/Icon-192.png',
      data: payload?.data || {},
    });
  });
}
