package com.qa11x.smoke;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import org.junit.jupiter.api.Test;

class DiscountCalculatorTest {

    @Test
    void appliesValidDiscounts() {
        assertEquals(170, DiscountCalculator.applyPercentDiscount(200, 15));
        assertEquals(0, DiscountCalculator.applyPercentDiscount(0, 0));
        assertEquals(0, DiscountCalculator.applyPercentDiscount(100, 100));
    }

    @Test
    void rejectsInvalidInputs() {
        assertThrows(IllegalArgumentException.class, () -> DiscountCalculator.applyPercentDiscount(-1, 10));
        assertThrows(IllegalArgumentException.class, () -> DiscountCalculator.applyPercentDiscount(100, -1));
        assertThrows(IllegalArgumentException.class, () -> DiscountCalculator.applyPercentDiscount(100, 101));
    }
}
