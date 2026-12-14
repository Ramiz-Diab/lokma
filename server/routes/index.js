// All routes in one place. Each router follows the course layout: route → controller.
import express from "express";
import { optionalAuth, requireAdmin, requireAuth } from "../middleware/auth.js";
import authRoutes from "./authRoute.js";
import * as me from "../controllers/profileController.js";
import * as kitchens from "../controllers/kitchenController.js";
import * as dishes from "../controllers/dishController.js";
import * as orders from "../controllers/orderController.js";
import * as admin from "../controllers/adminController.js";
import * as ai from "../controllers/aiController.js";
import { getMenu } from "../controllers/menuController.js";
import { loadKitchen, photoUpload, uploadPhoto } from "../controllers/uploadController.js";

const meRoutes = express.Router();
meRoutes.use(requireAuth);
meRoutes.get("/", me.getMe);
meRoutes.patch("/", me.updateMe);
meRoutes.delete("/", me.deleteMe);

const kitchenRoutes = express.Router();
kitchenRoutes.get("/", kitchens.listKitchens);
kitchenRoutes.post("/", requireAuth, kitchens.createKitchen);
kitchenRoutes.get("/mine", requireAuth, kitchens.getMyKitchen);
kitchenRoutes.patch("/mine", requireAuth, kitchens.updateMyKitchen);
kitchenRoutes.get("/mine/dishes", requireAuth, kitchens.getMyDishes);
kitchenRoutes.get("/:id", optionalAuth, kitchens.getKitchen);
kitchenRoutes.get("/:id/dishes", optionalAuth, kitchens.getKitchenDishes);
kitchenRoutes.get("/:id/reviews", optionalAuth, kitchens.getKitchenReviews);

const dishRoutes = express.Router();
dishRoutes.post("/", requireAuth, dishes.createDish);
dishRoutes.get("/:id", optionalAuth, dishes.getDish);
dishRoutes.patch("/:id", requireAuth, dishes.updateDish);
dishRoutes.delete("/:id", requireAuth, dishes.deleteDish);
dishRoutes.put("/:id/days/:day", requireAuth, dishes.setPortions);

const orderRoutes = express.Router();
orderRoutes.use(requireAuth);
orderRoutes.post("/", orders.createOrder);
orderRoutes.get("/", orders.getMyOrders);
orderRoutes.get("/kitchen", orders.getKitchenOrders);
orderRoutes.get("/:id", orders.getOrder);
orderRoutes.patch("/:id/status", orders.changeStatus);
orderRoutes.get("/:id/pickup-address", orders.getPickupAddress);
orderRoutes.get("/:id/messages", orders.getMessages);
orderRoutes.post("/:id/messages", orders.sendMessage);
orderRoutes.post("/:id/review", orders.submitReview);
orderRoutes.post("/:id/report", orders.submitReport);

const adminRoutes = express.Router();
adminRoutes.use(requireAuth, requireAdmin);
adminRoutes.get("/overview", admin.overview);
adminRoutes.get("/kitchens", admin.listKitchens);
adminRoutes.patch("/kitchens/:id/status", admin.setKitchenStatus);
adminRoutes.get("/reports", admin.listReports);
adminRoutes.patch("/reports/:id/resolve", admin.resolveReport);
adminRoutes.get("/statement", admin.monthlyStatement);

const aiRoutes = express.Router();
aiRoutes.post("/search", optionalAuth, ai.search);
aiRoutes.post("/recommend", optionalAuth, ai.recommendFor);
aiRoutes.post("/explain", optionalAuth, ai.explain);
aiRoutes.post("/draft", requireAuth, ai.draft);
aiRoutes.post("/forecast", requireAuth, ai.forecastFor);

const router = express.Router();
router.get("/health", (req, res) => res.json({ ok: true }));
router.use("/auth", authRoutes);
router.use("/me", meRoutes);
router.get("/menu", getMenu);
router.use("/kitchens", kitchenRoutes);
router.use("/dishes", dishRoutes);
router.use("/orders", orderRoutes);
router.use("/admin", adminRoutes);
router.use("/ai", aiRoutes);
router.post("/uploads", requireAuth, loadKitchen, photoUpload, uploadPhoto);

export default router;
