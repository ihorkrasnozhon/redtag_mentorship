@IsTest
private class SendEscalatedCasesBatchTest {

    @TestSetup
    static void setupData() {
        List<Case> testCases = new List<Case>();
        for (Integer i = 0; i < 50; i++) {
            testCases.add(new Case(
                Subject = 'Test Escalated Case ' + i,
                Description = 'Test Description',
                Priority = 'High',
                SLA_Escalated__c = true,
                Is_Sent_To_Delivery__c = false
            ));
        }
        insert testCases;
    }

    @IsTest
    static void testBatchSuccess() {
        Test.setMock(HttpCalloutMock.class, new DeliveryCalloutMock(200));

        Test.startTest();
        Database.executeBatch(new SendEscalatedCasesBatch(), 50);
        Test.stopTest();

        List<Case> updatedCases = [SELECT Id, Is_Sent_To_Delivery__c FROM Case WHERE Is_Sent_To_Delivery__c = TRUE];
        Assert.areEqual(50, updatedCases.size());

        List<Batch_Log__c> logs = [SELECT Id, Processed_Count__c, Failed_Count__c FROM Batch_Log__c];
        Assert.areEqual(1, logs.size());
        Assert.areEqual(50, logs[0].Processed_Count__c);
        Assert.areEqual(0, logs[0].Failed_Count__c);
    }

    @IsTest
    static void testInvocableAction() {
        Test.setMock(HttpCalloutMock.class, new DeliveryCalloutMock(200));

        Test.startTest();
        SendEscalatedCasesFlowAction.runBatch();
        Test.stopTest();

        List<Case> updatedCases = [SELECT Id FROM Case WHERE Is_Sent_To_Delivery__c = TRUE];
        Assert.areEqual(50, updatedCases.size());
    }

    @IsTest
    static void testScheduledBatch() {
        Test.setMock(HttpCalloutMock.class, new DeliveryCalloutMock(200));

        Test.startTest();
        String cronExpr = '0 0 0 15 3 ? 2030';
        String jobId = System.schedule('Test Scheduled Batch', cronExpr, new SendEscalatedCasesBatch());
        Test.stopTest();

        Assert.isNotNull(jobId);
    }

    @IsTest
    static void testBatchHttpError() {
        Test.setMock(HttpCalloutMock.class, new DeliveryCalloutMock(500));

        Test.startTest();
        Database.executeBatch(new SendEscalatedCasesBatch(), 50);
        Test.stopTest();

        List<Batch_Log__c> logs = [SELECT Id, Failed_Count__c FROM Batch_Log__c];
        Assert.areEqual(1, logs.size());
        Assert.areEqual(50, logs[0].Failed_Count__c);
    }
}