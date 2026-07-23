/**
 * Apex basics: custom exception classes and try/catch/finally. Debug-only.
 */
public with sharing class ApexBasicsExceptionHandling {
    public class AccountValidationException extends Exception {
    }

    public static void run() {
        try {
            validateAnnualRevenue(-100);
        } catch (AccountValidationException e) {
            System.debug('Caught custom exception: ' + e.getMessage());
        } finally {
            System.debug('Validation attempt finished.');
        }

        try {
            Integer result = divide(10, 0);
            System.debug('Unreachable: ' + result);
        } catch (System.MathException e) {
            System.debug('Caught system exception: ' + e.getMessage());
        }
    }

    private static void validateAnnualRevenue(Decimal revenue) {
        if (revenue < 0) {
            throw new AccountValidationException('Annual revenue cannot be negative: ' + revenue);
        }
    }

    private static Integer divide(Integer numerator, Integer denominator) {
        return numerator / denominator;
    }
}
