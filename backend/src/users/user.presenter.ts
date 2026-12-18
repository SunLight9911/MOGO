export type UserBody = {
  id: string;
  email: string;
  displayName: string | null;
  locale: "mn";
  premium: {
    active: boolean;
    plan: "premium_monthly" | "premium_yearly" | null;
    paidUntil: string | null;
  };
  createdAt: string;
};

type UserRow = {
  id: string;
  email: string;
  displayName: string | null;
  locale: string;
  premiumActive: boolean;
  premiumPlan: string | null;
  premiumPaidUntil: Date | null;
  createdAt: Date;
};

function premiumPlan(
  plan: string | null,
): "premium_monthly" | "premium_yearly" | null {
  if (plan === "premium_monthly" || plan === "premium_yearly") {
    return plan;
  }
  return null;
}

export function toUserBody(user: UserRow): UserBody {
  return {
    id: user.id,
    email: user.email,
    displayName: user.displayName,
    locale: "mn",
    premium: {
      active: user.premiumActive,
      plan: premiumPlan(user.premiumPlan),
      paidUntil: user.premiumPaidUntil
        ? user.premiumPaidUntil.toISOString()
        : null,
    },
    createdAt: user.createdAt.toISOString(),
  };
}
