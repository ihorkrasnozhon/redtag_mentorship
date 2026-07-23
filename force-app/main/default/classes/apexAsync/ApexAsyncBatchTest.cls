@IsTest
private class ApexAsyncBatchTest {
    @TestSetup
    static void makeData() {
        Account acc = new Account(Name = 'Batch Demo Account');
        insert acc;
        insert new Contact(LastName = 'Batch Demo Contact', AccountId = acc.Id);
    }

    @IsTest
    static void outerBatchChainsToInnerBatch() {
        Test.startTest();
        Database.executeBatch(new ApexAsyncOuterBatch());
        Test.stopTest(); // flushes the outer batch, whose finish() starts the inner batch

        // Asserting on a shared static log (rather than querying AsyncApexJob)
        // avoids relying on the org-wide job table being scoped to just this
        // test method - it isn't, if other tests start the same batch classes.
        List<String> log = ApexAsyncOuterBatch.executionLog;
        Assert.isTrue(log.contains('Outer batch finished'), 'Outer batch should have completed.');
        Assert.isTrue(log.contains('Inner batch finished'), 'Outer batch finish() should have started the inner batch.');
    }
}
