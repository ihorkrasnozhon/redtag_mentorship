/**
 * This class contains unit tests for validating the behavior of Apex classes
 * and triggers.
 *
 * Unit tests are class methods that verify whether a particular piece
 * of code is working properly. Unit test methods take no arguments,
 * commit no data to the database, and are flagged with the testMethod
 * keyword in the method definition.
 *
 * All test methods in an org are executed whenever Apex code is deployed
 * to a production org to confirm correctness, ensure code
 * coverage, and prevent regressions. All Apex classes are
 * required to have at least 75% code coverage in order to be deployed
 * to a production org. In addition, all triggers must have some code coverage.
 * 
 * The @isTest class annotation indicates this class only contains test
 * methods. Classes defined with the @isTest annotation do not count against
 * the org size limit for all Apex scripts.
 *
 * See the Apex Language Reference for more information about Testing and Code Coverage.
 */
@isTest
private class EngagementHealthBatchTest {

    @isTest
    static void testBatch() {
        List<Engagement__c> engagements = new List<Engagement__c>();
        for (Integer i = 0; i < 202; i++) {
            engagements.add(new Engagement__c(Name = 'eng' + i));
        }
        insert engagements;

        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 202; i++) {
            accounts.add(new Account(
                Name = 'acc' + i, 
                Engagement__c = engagements[i].Id, 
                Created_From_Flow__c = (Math.mod(i, 2) == 0)
            ));
        }
        insert accounts;

        EngagementHealthBatch batch = new EngagementHealthBatch();

        Test.startTest();
        Database.executeBatch(new EngagementHealthBatch(), 202);
        Test.stopTest();

        List<Engagement__c> updatedEngagements = [
            SELECT Id, Total_Accounts_Count__c, Flow_Created_Accounts_Count__c 
            FROM Engagement__c
        ];

        Assert.areEqual(202, updatedEngagements.size(), 'all accounts retrieved');
        
        for (Engagement__c e : updatedEngagements) {
            Assert.areEqual(1, e.Total_Accounts_Count__c, 'Total accounts should be 1');
        }

        List<Batch_Log__c> logs = [SELECT Id, Processed_Count__c, Failed_Count__c FROM Batch_Log__c];
        Assert.areEqual(1, logs.size());
        Assert.areEqual(202, logs[0].Processed_Count__c);
        Assert.areEqual(0, logs[0].Failed_Count__c);
    }

    @isTest
    static void testSchedulerRegistration() {
        String cronExp = '0 0 0 * * ?';

        Test.startTest();
        String jobId = System.schedule('test health job', cronExp, new EngagementHealthBatch());
        Test.stopTest();
        
        CronTrigger ct = [
            SELECT Id, CronExpression 
            FROM CronTrigger 
            WHERE Id = :jobId
        ];
        Assert.isNotNull(ct);
        Assert.areEqual(cronExp, ct.CronExpression);
    }
}