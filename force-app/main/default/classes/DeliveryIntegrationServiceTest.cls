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
private class DeliveryIntegrationServiceTest {

    @testSetup
    static void setupData() {
        Engagement__c eng = new Engagement__c(
            Name = 'Test Engagement',
            Flow_Created_Accounts_Count__c = 3,
            Total_Accounts_Count__c = 10
        );
        insert eng;
    }

    @isTest
    static void testSendEngagementToDeliveryAsync_Success() {
        Engagement__c eng = [SELECT Id FROM Engagement__c LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new DeliveryCalloutMock(200, '{"success": true}'));

        Test.startTest();
        DeliveryIntegrationService.sendEngagementToDeliveryAsync(new Set<Id>{ eng.Id });
        Test.stopTest();

        Engagement__c updatedEng = [SELECT Last_Sync_Status__c, Last_Sync_Error__c, Last_Sync_Date__c FROM Engagement__c WHERE Id = :eng.Id];
        Assert.areEqual('Delivered', updatedEng.Last_Sync_Status__c, 'should be Delivered');
        Assert.isNull(updatedEng.Last_Sync_Error__c, 'should be null');
        Assert.isNotNull(updatedEng.Last_Sync_Date__c, 'should not be null');
    }

    @isTest
    static void testSendEngagementToDelivery_Failure() {
        Engagement__c eng = [SELECT Id FROM Engagement__c LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new DeliveryCalloutMock(500, 'Internal Server Error'));

        Test.startTest();
        DeliveryIntegrationService.sendEngagementToDelivery(new Set<Id>{ eng.Id });
        Test.stopTest();

        Engagement__c updatedEng = [SELECT Last_Sync_Status__c, Last_Sync_Error__c FROM Engagement__c WHERE Id = :eng.Id];
        Assert.areEqual('Failed', updatedEng.Last_Sync_Status__c, 'status should be Failed');
        Assert.isTrue(updatedEng.Last_Sync_Error__c.contains('500'), 'should have 500 error code');
    }

    @isTest
    static void testGetStaffingStatusFromDelivery_Success() {
        Engagement__c eng = [SELECT Id FROM Engagement__c LIMIT 1];

        String jsonBody = '{"Staffing_Status__c": "Fully Staffed"}';
        Test.setMock(HttpCalloutMock.class, new DeliveryCalloutMock(200, jsonBody));

        Test.startTest();
        List<String> result = DeliveryIntegrationService.getStaffingStatusFromDelivery(new List<Id>{ eng.Id });
        Test.stopTest();

        Assert.areEqual(1, result.size());
        Assert.areEqual('status updated: Fully Staffed', result[0]);

        Engagement__c updatedEng = [SELECT Staffing_Status__c, Last_Sync_Status__c FROM Engagement__c WHERE Id = :eng.Id];
        Assert.areEqual('Fully Staffed', updatedEng.Staffing_Status__c);
        Assert.areEqual('Success', updatedEng.Last_Sync_Status__c);
    }

    @isTest
    static void testGetStaffingStatusFromDelivery_ServerError() {
        Engagement__c eng = [SELECT Id FROM Engagement__c LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new DeliveryCalloutMock(404, 'Not Found'));

        Test.startTest();
        List<String> result = DeliveryIntegrationService.getStaffingStatusFromDelivery(new List<Id>{ eng.Id });
        Test.stopTest();

        Assert.areEqual('returned an error: 404', result[0]);

        Engagement__c updatedEng = [SELECT Last_Sync_Status__c, Last_Sync_Error__c FROM Engagement__c WHERE Id = :eng.Id];
        Assert.areEqual('Failed', updatedEng.Last_Sync_Status__c);
        Assert.isTrue(updatedEng.Last_Sync_Error__c.contains('404'));
    }

    @isTest
    static void testGetStaffingStatusFromDelivery_Exception() {
        Engagement__c eng = [SELECT Id FROM Engagement__c LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new DeliveryCalloutMockFail());

        Test.startTest();
        List<String> result = DeliveryIntegrationService.getStaffingStatusFromDelivery(new List<Id>{ eng.Id });
        Test.stopTest();

        Assert.areEqual('unreachable org', result[0]);

        Engagement__c updatedEng = [SELECT Last_Sync_Status__c, Last_Sync_Error__c FROM Engagement__c WHERE Id = :eng.Id];
        Assert.areEqual('Failed', updatedEng.Last_Sync_Status__c);
        Assert.isTrue(updatedEng.Last_Sync_Error__c.contains('unreachable:'));
    }

    private class DeliveryCalloutMockFail implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            throw new CalloutException('Unauthorized / Endpoint unreachable');
        }
    }
}