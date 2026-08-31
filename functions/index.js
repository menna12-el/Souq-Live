const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

const db = admin.firestore();

// Helper to format Date into yyyy-MM-dd key in Egypt Timezone (UTC+2)
function getDateKey(timestamp) {
  if (!timestamp) return new Date().toISOString().split("T")[0];
  const date = timestamp.toDate ? timestamp.toDate() : new Date(timestamp);
  // Egypt is UTC+2. Adjusting time for UTC+2 to get correct local date key.
  const egyptOffset = 2 * 60 * 60 * 1000;
  const localDate = new Date(date.getTime() + egyptOffset);
  return localDate.toISOString().split("T")[0];
}

/**
 * Triggers when a new sale is created.
 * Updates the daily summary atomically.
 */
exports.onSaleCreated = functions.firestore
  .document("sales/{saleId}")
  .onCreate(async (snapshot, context) => {
    const saleData = snapshot.data();
    if (!saleData) return null;

    const dateKey = getDateKey(saleData.createdAt);
    const summaryRef = db.collection("dailySummaries").doc(dateKey);

    return db.runTransaction(async (transaction) => {
      const summaryDoc = await transaction.get(summaryRef);
      
      let salesCount = 0;
      let revenue = 0;
      let cost = 0;
      let profit = 0;
      let expenses = 0;
      let topProducts = {};

      if (summaryDoc.exists) {
        const data = summaryDoc.data();
        salesCount = data.salesCount || 0;
        revenue = data.revenue || 0;
        cost = data.cost || 0;
        profit = data.profit || 0;
        expenses = data.expenses || 0;
        topProducts = data.topProducts || {};
      }

      // Add sale details
      salesCount += 1;
      revenue += saleData.total || 0;
      cost += saleData.totalCost || 0;
      profit += saleData.profit || 0;

      // Update top products list
      if (saleData.items && Array.isArray(saleData.items)) {
        saleData.items.forEach((item) => {
          const prodId = item.productId;
          if (prodId) {
            topProducts[prodId] = (topProducts[prodId] || 0) + (item.qty || 0);
          }
        });
      }

      transaction.set(summaryRef, {
        salesCount,
        revenue,
        cost,
        profit,
        expenses,
        topProducts,
        date: saleData.createdAt || admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    });
  });

/**
 * Triggers when a new expense is created.
 * Updates the daily summary atomically.
 */
exports.onExpenseCreated = functions.firestore
  .document("expenses/{expenseId}")
  .onCreate(async (snapshot, context) => {
    const expenseData = snapshot.data();
    if (!expenseData) return null;

    const dateKey = getDateKey(expenseData.createdAt);
    const summaryRef = db.collection("dailySummaries").doc(dateKey);

    return db.runTransaction(async (transaction) => {
      const summaryDoc = await transaction.get(summaryRef);

      let salesCount = 0;
      let revenue = 0;
      let cost = 0;
      let profit = 0;
      let expenses = 0;
      let topProducts = {};

      if (summaryDoc.exists) {
        const data = summaryDoc.data();
        salesCount = data.salesCount || 0;
        revenue = data.revenue || 0;
        cost = data.cost || 0;
        profit = data.profit || 0;
        expenses = data.expenses || 0;
        topProducts = data.topProducts || {};
      }

      expenses += expenseData.amount || 0;

      transaction.set(summaryRef, {
        salesCount,
        revenue,
        cost,
        profit,
        expenses,
        topProducts,
        date: expenseData.createdAt || admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    });
  });

/**
 * Triggers when a summary rebuild request is submitted.
 * Recalculates all sales and expenses for a given day.
 */
exports.onRebuildRequestCreated = functions.firestore
  .document("rebuildRequests/{requestId}")
  .onCreate(async (snapshot, context) => {
    const reqData = snapshot.data();
    if (!reqData || reqData.status !== "pending") return null;

    const dateKey = reqData.dateKey;
    const reqRef = snapshot.ref;

    try {
      // 1. Calculate boundaries of the day in UTC
      const startOfDay = new Date(dateKey + "T00:00:00.000Z");
      // Adjust timezone shift for Egypt (UTC+2) to query the correct local range
      const egyptOffset = 2 * 60 * 60 * 1000;
      const rangeStart = new Date(startOfDay.getTime() - egyptOffset);
      const rangeEnd = new Date(rangeStart.getTime() + 24 * 60 * 60 * 1000);

      // 2. Fetch all sales for this range
      const salesSnapshot = await db.collection("sales")
        .where("createdAt", ">=", admin.firestore.Timestamp.fromDate(rangeStart))
        .where("createdAt", "<", admin.firestore.Timestamp.fromDate(rangeEnd))
        .get();

      // 3. Fetch all expenses for this range
      const expensesSnapshot = await db.collection("expenses")
        .where("createdAt", ">=", admin.firestore.Timestamp.fromDate(rangeStart))
        .where("createdAt", "<", admin.firestore.Timestamp.fromDate(rangeEnd))
        .get();

      let salesCount = 0;
      let revenue = 0;
      let cost = 0;
      let profit = 0;
      let expenses = 0;
      const topProducts = {};

      // 4. Aggregate sales data
      salesSnapshot.forEach((doc) => {
        const sale = doc.data();
        salesCount += 1;
        revenue += sale.total || 0;
        cost += sale.totalCost || 0;
        profit += sale.profit || 0;

        if (sale.items && Array.isArray(sale.items)) {
          sale.items.forEach((item) => {
            const prodId = item.productId;
            if (prodId) {
              topProducts[prodId] = (topProducts[prodId] || 0) + (item.qty || 0);
            }
          });
        }
      });

      // 5. Aggregate expenses data
      expensesSnapshot.forEach((doc) => {
        const exp = doc.data();
        expenses += exp.amount || 0;
      });

      // 6. Write rebuilt summary
      const summaryRef = db.collection("dailySummaries").doc(dateKey);
      await summaryRef.set({
        salesCount,
        revenue,
        cost,
        profit,
        expenses,
        topProducts,
        date: admin.firestore.Timestamp.fromDate(new Date(dateKey + "T12:00:00.000Z")),
      });

      // 7. Mark request as completed
      return reqRef.update({
        status: "success",
        completedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    } catch (error) {
      console.error("Rebuild failed for date: " + dateKey, error);
      return reqRef.update({
        status: "failed",
        error: error.message,
        completedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  });
