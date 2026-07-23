@IsTest
private class ApexAsyncChainedQueueableTest {
    @IsTest
    static void chainStopsImmediatelyWhenAlreadyAtTheConfiguredMaxDepth() {
        // Lower the depth cap (via the @TestVisible backdoor) to 1. The
        // first real, System.enqueueJob-driven execution already sees stack
        // depth 1 (confirmed against a real org - it doesn't start at 0), so
        // with max depth also 1 it stops immediately without attempting to
        // chain at all - the one scenario involving this class that's fully
        // safe to drive through the real async queue in a test.
        ApexAsyncChainedQueueable.demoMaxDepth = 1;

        Test.startTest();
        System.enqueueJob(new ApexAsyncChainedQueueable());
        Test.stopTest();

        Assert.areEqual(
            new List<String>{ 'Depth 1 executed', 'Chain stopped at depth 1' },
            ApexAsyncChainedQueueable.executionLog,
            'Should execute once and stop, since it starts already at the configured max depth.'
        );
    }

    @IsTest
    static void chainingEvenOneRealHopHitsThePlatformTestLimit() {
        // This is a real, documented Salesforce quirk worth knowing, and a
        // stricter one than you might expect: the default depth (3, or even
        // just 2) runs perfectly fine in production, but letting this class
        // actually chain - even a single hop - while going through
        // Test.startTest()/System.enqueueJob()/Test.stopTest() throws
        // "System.AsyncException: Maximum stack depth has been reached."
        // Querying System.AsyncInfo from inside a real chained execution
        // appears to interact with the test-context depth guard more
        // strictly than a hand-rolled counter does (see the git history of
        // this file - the earlier constructor-parameter version tolerated
        // exactly one real hop). Rather than avoid the scenario, this test
        // documents it directly instead of pretending any chaining here is
        // unit-testable end-to-end.
        Test.startTest();
        System.enqueueJob(new ApexAsyncChainedQueueable());
        try {
            Test.stopTest();
            Assert.fail('Expected the platform to enforce its queueable chaining depth limit in test context.');
        } catch (System.AsyncException e) {
            Assert.isTrue(
                e.getMessage().contains('Maximum stack depth'),
                'Expected the platform\'s chain-depth governor message, got: ' + e.getMessage()
            );
        }
    }
}
