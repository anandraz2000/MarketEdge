import { Router, type IRouter } from "express";

const router: IRouter = Router();

// Trading assumptions: Lot size=25, Avg win=₹75/unit, Avg loss=₹40/unit,
// 16 trades/month, 60% win rate, ₹185 charges/trade (STT+brokerage+exchange+GST+stamp)
function calcMonthly(lots: number): number {
  const units = lots * 25;
  const wins = 16 * 0.6;
  const losses = 16 * 0.4;
  return Math.round(wins * units * 75 - losses * units * 40 - 185 * 16);
}

const PLANS = [
  {
    id: "nano",
    name: "Nano",
    emoji: "⚡",
    capital: 30000,
    capital_label: "~₹30,000",
    lots: 1,
    price_per_month: 499,
    real_monthly: calcMonthly(1),
    description: "Entry-level starter plan. 1 lot per signal. Perfect for beginners with ₹30K capital.",
    color: "#A78BFA",
    free_trial_days: 9,
    profit_share_pct: 10,
    profit_share_note: "Charged on net profit after taxes & brokerage. No share during free trial.",
  },
  {
    id: "micro",
    name: "Micro",
    emoji: "💧",
    capital: 60000,
    capital_label: "~₹60,000",
    lots: 2,
    price_per_month: 999,
    real_monthly: calcMonthly(2),
    description: "Small trader plan. 2 lots per signal. Doubles your exposure with ₹60K capital.",
    color: "#38BDF8",
    free_trial_days: 9,
    profit_share_pct: 10,
    profit_share_note: "Charged on net profit after taxes & brokerage. No share during free trial.",
  },
  {
    id: "bronze",
    name: "Bronze",
    emoji: "🥉",
    capital: 90000,
    capital_label: "~₹90,000",
    lots: 3,
    price_per_month: 1999,
    real_monthly: calcMonthly(3),
    description: "Standard plan. 3 lots per signal. Best for traders with steady capital of ₹90K.",
    color: "#CD7F32",
    free_trial_days: 9,
    profit_share_pct: 10,
    profit_share_note: "Charged on net profit after taxes & brokerage. No share during free trial.",
  },
  {
    id: "silver",
    name: "Silver",
    emoji: "🥈",
    capital: 150000,
    capital_label: "~₹1.5 Lakh",
    lots: 5,
    price_per_month: 2999,
    real_monthly: calcMonthly(5),
    description: "Advanced plan. 5 lots per signal. Priority alerts + weekly review calls.",
    color: "#C0C0C0",
    free_trial_days: 9,
    profit_share_pct: 10,
    profit_share_note: "Charged on net profit after taxes & brokerage. No share during free trial.",
  },
  {
    id: "gold",
    name: "Gold",
    emoji: "🥇",
    capital: 210000,
    capital_label: "~₹2.1 Lakh",
    lots: 7,
    price_per_month: 3999,
    real_monthly: calcMonthly(7),
    description: "Gold tier. 7 lots per signal. Dedicated support + live chat access.",
    color: "#FFD700",
    free_trial_days: 9,
    profit_share_pct: 10,
    profit_share_note: "Charged on net profit after taxes & brokerage. No share during free trial.",
  },
  {
    id: "platinum",
    name: "Platinum",
    emoji: "💎",
    capital: 300000,
    capital_label: "~₹3.0 Lakh",
    lots: 10,
    price_per_month: 5999,
    real_monthly: calcMonthly(10),
    description: "VIP tier. 10 lots per signal. Portfolio manager access + strategy calls.",
    color: "#E5E4E2",
    free_trial_days: 9,
    profit_share_pct: 10,
    profit_share_note: "Charged on net profit after taxes & brokerage. No share during free trial.",
  },
  {
    id: "elite",
    name: "Elite",
    emoji: "👑",
    capital: 450000,
    capital_label: "~₹4.5 Lakh",
    lots: 15,
    price_per_month: 7999,
    real_monthly: calcMonthly(15),
    description: "Elite access. 15 lots per signal. Personal advisor + institutional-grade signals.",
    color: "#FF6EC7",
    free_trial_days: 9,
    profit_share_pct: 10,
    profit_share_note: "Charged on net profit after taxes & brokerage. No share during free trial.",
  },
  {
    id: "ultra",
    name: "Ultra",
    emoji: "🔥",
    capital: 600000,
    capital_label: "~₹6.0 Lakh",
    lots: 20,
    price_per_month: 9999,
    real_monthly: calcMonthly(20),
    description: "Flagship plan. 20 lots per signal. White-glove service + dedicated account manager.",
    color: "#FF4500",
    free_trial_days: 9,
    profit_share_pct: 10,
    profit_share_note: "Charged on net profit after taxes & brokerage. No share during free trial.",
  },
];

router.get("/plans", async (_req, res): Promise<void> => {
  res.json({ plans: PLANS });
});

export default router;
