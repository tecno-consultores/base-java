package com.qa11x.gradle;

/**
 * Pure Java helper validating Gradle 9 + JaCoCo offline execution.
 */
public final class PricingCalculator {

    private PricingCalculator() {
    }

    public static int applyDiscount(final int amount, final int percent) {
        if (amount < 0 || percent < 0 || percent > 100) {
            throw new IllegalArgumentException("Invalid amount or percent.");
        }
        return amount - (amount * percent) / 100;
    }
}
