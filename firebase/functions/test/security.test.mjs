// Firestore and Storage security rules: who can read and write what, straight from the app.
import { test, before, after } from "node:test";
import { readFileSync } from "node:fs";
import {
  initializeTestEnvironment, assertFails, assertSucceeds,
} from "@firebase/rules-unit-testing";
import {
  doc, getDoc, setDoc, updateDoc, addDoc, collection, getDocs, query, where, serverTimestamp, Timestamp,
} from "firebase/firestore";
import { ref, uploadBytes, getBytes } from "firebase/storage";

let env;
const COOK = "cook1", CUSTOMER = "cust1", STRANGER = "strg1", ADMIN = "admin1";

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-lokma",
    firestore: { host: "127.0.0.1", port: 8080, rules: readFileSync("../firestore.rules", "utf8") },
    storage: { host: "127.0.0.1", port: 9199, rules: readFileSync("../storage.rules", "utf8") },
  });
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "profiles/admin1"), { full_name: "a", locale: "ar", town: null, avoid_allergens: [], is_admin: true });
    await setDoc(doc(db, "profiles/cust1"), { full_name: "c", locale: "ar", town: null, avoid_allergens: ["dairy"] });
    await setDoc(doc(db, "kitchens/cook1"), { owner_id: COOK, name: "k", status: "approved" });
    await setDoc(doc(db, "kitchens/cook1/private/info"), { address: "secret street" });
    await setDoc(doc(db, "kitchens/cook9"), { owner_id: "cook9", name: "p", status: "pending" });
    await setDoc(doc(db, "dishes/pub"), { kitchen_id: COOK, is_public: true, open_days: ["2026-12-14"] });
    await setDoc(doc(db, "dishes/hidden"), { kitchen_id: COOK, is_public: false, open_days: [] });
    await setDoc(doc(db, "orders/o1"), { customer_id: CUSTOMER, kitchen_id: COOK, status: "sent" });
    await setDoc(doc(db, "reviews/o1"), { kitchen_id: COOK, stars: 5, comment: "" });
    await setDoc(doc(db, "reports/r1"), { reporter_id: CUSTOMER, status: "open" });
    await setDoc(doc(db, "counters/orders"), { next: 5 });
  });
});
after(async () => { await env?.cleanup(); });

const as = (uid) => (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).firestore();

test("profiles: own only, and is_admin can never be set from the app", async () => {
  await assertSucceeds(getDoc(doc(as(CUSTOMER), "profiles/cust1")));
  await assertFails(getDoc(doc(as(STRANGER), "profiles/cust1")), "avoid list is private");
  await assertSucceeds(getDoc(doc(as(ADMIN), "profiles/cust1")));
  await assertSucceeds(updateDoc(doc(as(CUSTOMER), "profiles/cust1"), { full_name: "new", avoid_allergens: ["eggs"] }));
  await assertFails(updateDoc(doc(as(CUSTOMER), "profiles/cust1"), { is_admin: true }));
  await assertFails(updateDoc(doc(as(CUSTOMER), "profiles/cust1"), { avoid_allergens: ["plutonium"] }));
  await assertFails(setDoc(doc(as(STRANGER), "profiles/strg1"), { full_name: "", locale: "ar", town: null, avoid_allergens: [], is_admin: true }));
  await assertSucceeds(setDoc(doc(as(STRANGER), "profiles/strg1"), { full_name: "", locale: "ar", town: null, avoid_allergens: [] }));
  await assertFails(setDoc(doc(as(STRANGER), "profiles/cust1"), { full_name: "", locale: "ar", town: null, avoid_allergens: [] }));
});

test("kitchens: approved are public, address is private, no writes from the app", async () => {
  await assertSucceeds(getDoc(doc(as(null), "kitchens/cook1")));
  await assertFails(getDoc(doc(as(null), "kitchens/cook9")), "pending kitchen hidden");
  await assertFails(getDoc(doc(as(CUSTOMER), "kitchens/cook1/private/info")));
  await assertSucceeds(getDoc(doc(as(COOK), "kitchens/cook1/private/info")));
  await assertSucceeds(getDoc(doc(as(ADMIN), "kitchens/cook1/private/info")));
  await assertFails(updateDoc(doc(as(COOK), "kitchens/cook1"), { status: "approved", rating_avg: 5 }));
  await assertSucceeds(getDocs(query(collection(as(null), "kitchens"), where("status", "==", "approved"))));
});

test("dishes: public ones for everyone, hidden ones only for the cook", async () => {
  await assertSucceeds(getDoc(doc(as(null), "dishes/pub")));
  await assertFails(getDoc(doc(as(CUSTOMER), "dishes/hidden")));
  await assertSucceeds(getDoc(doc(as(COOK), "dishes/hidden")));
  await assertSucceeds(getDocs(query(collection(as(null), "dishes"), where("is_public", "==", true),
    where("open_days", "array-contains", "2026-12-14"))));
  await assertFails(getDocs(collection(as(CUSTOMER), "dishes")), "can't list everything");
  await assertSucceeds(getDocs(query(collection(as(COOK), "dishes"), where("kitchen_id", "==", COOK))));
  await assertFails(updateDoc(doc(as(COOK), "dishes/pub"), { allergens_confirmed_at: null }), "dishes change through functions only");
});

test("orders and chat: only the two parties", async () => {
  await assertSucceeds(getDoc(doc(as(CUSTOMER), "orders/o1")));
  await assertSucceeds(getDoc(doc(as(COOK), "orders/o1")));
  await assertFails(getDoc(doc(as(STRANGER), "orders/o1")));
  await assertFails(updateDoc(doc(as(CUSTOMER), "orders/o1"), { status: "picked_up" }));
  await assertFails(setDoc(doc(as(CUSTOMER), "orders/o2"), { customer_id: CUSTOMER, kitchen_id: COOK, status: "sent" }));
  await assertSucceeds(getDocs(query(collection(as(CUSTOMER), "orders"), where("customer_id", "==", CUSTOMER))));
  await assertFails(getDocs(query(collection(as(STRANGER), "orders"), where("kitchen_id", "==", COOK))));

  const msgs = (uid) => collection(as(uid), "orders/o1/messages");
  await assertSucceeds(addDoc(msgs(CUSTOMER), { sender_id: CUSTOMER, body: "مرحبا", created_at: serverTimestamp() }));
  await assertSucceeds(addDoc(msgs(COOK), { sender_id: COOK, body: "أهلا", created_at: serverTimestamp() }));
  await assertFails(addDoc(msgs(STRANGER), { sender_id: STRANGER, body: "hi", created_at: serverTimestamp() }));
  await assertFails(addDoc(msgs(CUSTOMER), { sender_id: COOK, body: "spoof", created_at: serverTimestamp() }));
  await assertFails(addDoc(msgs(CUSTOMER), { sender_id: CUSTOMER, body: "   ", created_at: serverTimestamp() }));
  await assertFails(addDoc(msgs(CUSTOMER), { sender_id: CUSTOMER, body: "old", created_at: Timestamp.fromMillis(0) }));
  await assertSucceeds(getDocs(msgs(COOK)));
  await assertFails(getDocs(msgs(STRANGER)));
});

test("reviews public, reports private, server collections closed", async () => {
  await assertSucceeds(getDoc(doc(as(null), "reviews/o1")));
  await assertFails(setDoc(doc(as(CUSTOMER), "reviews/o1"), { kitchen_id: COOK, stars: 1 }));
  await assertSucceeds(getDoc(doc(as(CUSTOMER), "reports/r1")));
  await assertFails(getDoc(doc(as(COOK), "reports/r1")));
  await assertSucceeds(getDoc(doc(as(ADMIN), "reports/r1")));
  await assertFails(getDoc(doc(as(ADMIN), "counters/orders")));
  await assertFails(setDoc(doc(as(CUSTOMER), "login_codes/x"), { code_hash: "" }));
});

test("storage: only the cook uploads to their own folder; photos are public", async () => {
  const img = new Uint8Array([0xff, 0xd8, 0xff]);
  const st = (uid) => (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).storage();
  await assertSucceeds(uploadBytes(ref(st(COOK), "photos/cook1/a.jpg"), img, { contentType: "image/jpeg" }));
  await assertFails(uploadBytes(ref(st(CUSTOMER), "photos/cook1/b.jpg"), img, { contentType: "image/jpeg" }));
  await assertFails(uploadBytes(ref(st(COOK), "photos/cook1/c.exe"), img, { contentType: "application/octet-stream" }));
  await assertSucceeds(getBytes(ref(st(null), "photos/cook1/a.jpg")));
});
