// Every Cloud Function the app calls. See common.ts for the security model.
// Served by the Firebase emulators locally and by Vercel in production (http.ts).
export { sendLoginCode, verifyLoginCode } from "./login.js";
export { saveKitchen, saveDish, setDishActive, deleteDish, setDishDay } from "./kitchens.js";
export { placeOrder, setOrderStatus, getPickupAddress, expireStaleOrders } from "./orders.js";
export { submitReview, submitReport } from "./social.js";
export {
  adminSetKitchenStatus, adminKitchens, adminResolveReport, adminOverview, adminMonthlyStatement,
} from "./admin.js";
export { deleteAccount } from "./account.js";
export { ai } from "./ai.js";
export { photoUploadTicket } from "./photos.js";
