@IsTest
private class IntegrationAccountRestResourceTest {
    @TestSetup
    static void makeData() {
        insert new Account(Name = 'Existing Account', Industry = 'Technology', AnnualRevenue = 100);
    }

    @IsTest
    static void doGet_returnsMatchingAccount() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        setUpRequest('GET', '/services/apexrest/v1/accounts/' + acc.Id, null);

        Test.startTest();
        IntegrationAccountRestResource.doGet();
        Test.stopTest();

        Assert.areEqual(200, RestContext.response.statusCode, 'Expected a 200 for an existing account.');
        IntegrationAccountResponseDto responseDto = deserializeResponse();
        Assert.isTrue(responseDto.success, 'Response should report success.');
        Assert.areEqual('Existing Account', responseDto.account.name, 'Returned DTO should match the queried account.');
    }

    @IsTest
    static void doGet_missingAccount_returns404() {
        setUpRequest('GET', '/services/apexrest/v1/accounts/001000000000000AAA', null);

        Test.startTest();
        IntegrationAccountRestResource.doGet();
        Test.stopTest();

        Assert.areEqual(404, RestContext.response.statusCode, 'Expected a 404 for a non-existent account.');
    }

    @IsTest
    static void doPost_createsAccountFromDto() {
        IntegrationAccountDto accountDto = new IntegrationAccountDto();
        accountDto.name = 'Created via REST';
        setUpRequest('POST', '/services/apexrest/v1/accounts', JSON.serialize(new IntegrationAccountRequestDto(accountDto)));

        Test.startTest();
        IntegrationAccountRestResource.doPost();
        Test.stopTest();

        Assert.areEqual(201, RestContext.response.statusCode, 'Expected a 201 for a successful create.');
        Assert.areEqual(
            1,
            [SELECT COUNT() FROM Account WHERE Name = 'Created via REST'],
            'Account should have been inserted.'
        );
    }

    @IsTest
    static void doPost_missingName_returns400() {
        IntegrationAccountRequestDto requestDto = new IntegrationAccountRequestDto(new IntegrationAccountDto());
        setUpRequest('POST', '/services/apexrest/v1/accounts', JSON.serialize(requestDto));

        Test.startTest();
        IntegrationAccountRestResource.doPost();
        Test.stopTest();

        Assert.areEqual(400, RestContext.response.statusCode, 'Expected a 400 when account.name is missing.');
    }

    private static void setUpRequest(String method, String uri, String body) {
        RestRequest request = new RestRequest();
        request.requestURI = uri;
        request.httpMethod = method;
        if (body != null) {
            request.requestBody = Blob.valueOf(body);
        }
        RestContext.request = request;
        RestContext.response = new RestResponse();
    }

    private static IntegrationAccountResponseDto deserializeResponse() {
        return (IntegrationAccountResponseDto) JSON.deserialize(
            RestContext.response.responseBody.toString(),
            IntegrationAccountResponseDto.class
        );
    }
}
