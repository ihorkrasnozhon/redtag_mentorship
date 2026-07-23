@IsTest
private class LwcAccountControllerTest {
    @TestSetup
    static void makeData() {
        insert new Account(Name = 'Original Name', Industry = 'Technology', AnnualRevenue = 1000);
    }

    @IsTest
    static void getAccounts_returnsInsertedAccount() {
        Test.startTest();
        List<Account> results = LwcAccountController.getAccounts();
        Test.stopTest();

        Assert.areEqual(1, results.size(), 'Expected exactly one account from test setup.');
        Assert.areEqual('Original Name', results[0].Name, 'Account name should match test data.');
    }

    @IsTest
    static void updateAccountName_updatesTheRecord() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        LwcAccountController.updateAccountName(acc.Id, 'Renamed by demo');
        Test.stopTest();

        Account updated = [SELECT Name FROM Account WHERE Id = :acc.Id];
        Assert.areEqual('Renamed by demo', updated.Name, 'Account name should reflect the update.');
    }

    @IsTest
    static void updateAccountName_blankName_throwsHandledException() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        try {
            LwcAccountController.updateAccountName(acc.Id, '  ');
            Assert.fail('Expected an AuraHandledException for a blank name.');
        } catch (AuraHandledException e) {
            Assert.isTrue(true, 'Blank name correctly rejected.');
        }
        Test.stopTest();
    }
}
