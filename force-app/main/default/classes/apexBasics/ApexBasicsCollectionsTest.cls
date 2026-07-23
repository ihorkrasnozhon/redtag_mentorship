@IsTest
private class ApexBasicsCollectionsTest {
    @IsTest
    static void run_executesAllExamplesWithoutError() {
        Test.startTest();
        ApexBasicsCollections.run();
        Test.stopTest();

        Assert.isTrue(true, 'ApexBasicsCollections.run() should complete without throwing.');
    }
}
