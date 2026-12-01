package com.qa11x.smoke;

/**
 * Simple bounded arithmetic helper used to validate offline QA-11X toolchains.
 */
public final class DiscountCalculator {

    private DiscountCalculator() {
    }

    public static int applyPercentDiscount(final int amount, final int percent) {
        if (amount < 0 || percent < 0 || percent > 100) {
            throw new IllegalArgumentException("Amount must be >= 0 and percent in [0, 100].");
        }
        return amount - (amount * percent) / 100;
    }
}
