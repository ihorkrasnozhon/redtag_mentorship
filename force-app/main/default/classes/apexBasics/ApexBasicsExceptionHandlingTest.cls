@IsTest
private class ApexBasicsExceptionHandlingTest {
    @IsTest
    static void run_executesAllExamplesWithoutError() {
        Test.startTest();
        ApexBasicsExceptionHandling.run();
        Test.stopTest();

        Assert.isTrue(true, 'ApexBasicsExceptionHandling.run() should complete without throwing.');
    }
}
