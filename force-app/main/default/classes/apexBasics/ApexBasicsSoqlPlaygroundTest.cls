@IsTest
private class ApexBasicsSoqlPlaygroundTest {
    @TestSetup
    static void makeData() {
        Account acc = new Account(Name = 'SOQL Playground Account', Industry = 'Technology');
        insert acc;
        insert new Contact(LastName = 'SOQL Playground Contact', AccountId = acc.Id);
    }

    @IsTest
    static void run_executesAllQueriesWithoutError() {
        Test.startTest();
        ApexBasicsSoqlPlayground.run();
        Test.stopTest();

        Assert.isTrue(true, 'ApexBasicsSoqlPlayground.run() should complete without throwing.');
    }
}
