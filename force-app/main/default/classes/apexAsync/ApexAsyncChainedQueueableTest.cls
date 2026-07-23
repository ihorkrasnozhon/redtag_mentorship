@IsTest
private class ApexAsyncChainedQueueableTest {
    @IsTest
    static void stepThreeLogsAndDoesNotChainFurther() {
        new ApexAsyncChainedQueueableStepThree().execute(null);

        Assert.areEqual(
            new List<String>{ 'Step 3 executed - chain complete' },
            ApexAsyncChainedQueueableStepOne.executionLog,
            'Step 3 ends the chain.'
        );
    }

    @IsTest
    static void stepThreeRunsThroughTheRealAsyncQueue() {
        Test.startTest();
        System.enqueueJob(new ApexAsyncChainedQueueableStepThree());
        Test.stopTest();

        Assert.isTrue(
            ApexAsyncChainedQueueableStepOne.executionLog.contains('Step 3 executed - chain complete'),
            'Step 3 should execute correctly via the real queueable mechanism (System.enqueueJob).'
        );
    }

    @IsTest
    static void chainingThreeLevelsDeepHitsThePlatformStackDepthLimitInTests() {
        // This is a real, documented Salesforce quirk worth knowing: the
        // exact same chain (Step 1 -> Step 2 -> Step 3) runs perfectly fine
        // in production, but Salesforce's test context enforces a "maximum
        // stack depth" on queueable chaining, and three real levels deep
        // exceeds it. Rather than avoid the scenario, this test documents it
        // directly instead of pretending the full chain is unit-testable
        // end-to-end.
        Test.startTest();
        System.enqueueJob(new ApexAsyncChainedQueueableStepOne());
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
