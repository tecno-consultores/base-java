package com.qa11x.gradle;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import org.junit.jupiter.api.Test;

class PricingCalculatorTest {

    @Test
    void computesValidDiscounts() {
        assertEquals(850, PricingCalculator.applyDiscount(1000, 15));
        assertEquals(0, PricingCalculator.applyDiscount(100, 100));
    }

    @Test
    void rejectsInvalidInputs() {
        assertThrows(IllegalArgumentException.class, () -> PricingCalculator.applyDiscount(-1, 10));
        assertThrows(IllegalArgumentException.class, () -> PricingCalculator.applyDiscount(100, 101));
    }
}
