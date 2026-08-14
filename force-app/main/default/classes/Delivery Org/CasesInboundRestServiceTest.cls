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
private class CasesInboundRestServiceTest {

    @isTest
    static void testReceiveSingleCaseSuccess() {
        List<CasesRequestDTO> requests = new List<CasesRequestDTO>();
        CasesRequestDTO reqDTO = new CasesRequestDTO();
        reqDTO.salesCaseId = '123456789123456789';
        reqDTO.subject = 'subject';
        reqDTO.description = 'description';
        reqDTO.priority = 'Low';
        requests.add(reqDTO);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/CasesInbound/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requests));

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        CasesResponseDTO resDTO = CasesInboundRestService.receiveCases();
        Test.stopTest();

        Assert.areEqual(200, RestContext.response.statusCode);
        Assert.areEqual(1, resDTO.successfulSalesIds.size());
        Assert.areEqual('123456789123456789', resDTO.successfulSalesIds[0]);

        Case createdCase = [SELECT Id, Subject, Sales_Case_ID__c FROM Case WHERE Sales_Case_ID__c = '123456789123456789' LIMIT 1];
        Assert.areEqual('subject', createdCase.Subject);
    }

    @isTest
    static void testReceiveMultipleCasesSuccess() {
        List<CasesRequestDTO> requests = new List<CasesRequestDTO>();

        for(Integer i = 0; i<500; i++) {
            CasesRequestDTO reqDTO = new CasesRequestDTO();
            reqDTO.salesCaseId = '12345678912345' + String.valueOf(i).leftPad(4, '0');
            reqDTO.subject = 'subject'+i;
            reqDTO.description = 'description'+i;
            reqDTO.priority = 'High';
            requests.add(reqDTO);
        }

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/CasesInbound/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requests));

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        CasesResponseDTO resDTO = CasesInboundRestService.receiveCases();
        Test.stopTest();

        Assert.areEqual(200, RestContext.response.statusCode);
        Assert.areEqual(500, resDTO.successfulSalesIds.size());

        Integer createdCount = [SELECT COUNT() FROM Case WHERE Origin = 'Sales ORG'];
        Assert.areEqual(500, createdCount);
    }

    @IsTest
    static void testEmptyBodyError() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/CasesInbound/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('');

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        CasesResponseDTO responseDto = CasesInboundRestService.receiveCases();
        Test.stopTest();

        Assert.areEqual(400, RestContext.response.statusCode);
        Assert.areEqual('Empty request body', responseDto.message);
    }
}