/**
 * Inbound Apex REST example - exposes Account read/create over
 * /services/apexrest/v1/accounts, using the same DTOs as the outbound
 * callout so the wire shape is consistent both directions.
 */
@RestResource(urlMapping = '/v1/accounts/*')
global with sharing class IntegrationAccountRestResource {
    @HttpGet
    global static void doGet() {
        RestRequest request = RestContext.request;
        RestResponse response = RestContext.response;

        Id accountId = parseIdFromUrl(request.requestURI);
        List<Account> accounts = [
            SELECT Id, Name, Industry, AnnualRevenue
            FROM Account
            WHERE Id = :accountId
            WITH USER_MODE
        ];

        if (accounts.isEmpty()) {
            response.statusCode = 404;
            writeBody(response, IntegrationAccountResponseDto.ofError('Account not found.'));
            return;
        }

        response.statusCode = 200;
        writeBody(response, IntegrationAccountResponseDto.ofSuccess(new IntegrationAccountDto(accounts[0])));
    }

    @HttpPost
    global static void doPost() {
        RestRequest request = RestContext.request;
        RestResponse response = RestContext.response;

        IntegrationAccountRequestDto requestDto = (IntegrationAccountRequestDto) JSON.deserialize(
            request.requestBody.toString(),
            IntegrationAccountRequestDto.class
        );

        if (requestDto.account == null || String.isBlank(requestDto.account.name)) {
            response.statusCode = 400;
            writeBody(response, IntegrationAccountResponseDto.ofError('account.name is required.'));
            return;
        }

        Account acc = requestDto.account.toSObject();
        insert as user acc;

        response.statusCode = 201;
        writeBody(response, IntegrationAccountResponseDto.ofSuccess(new IntegrationAccountDto(acc)));
    }

    private static void writeBody(RestResponse response, IntegrationAccountResponseDto dto) {
        response.responseBody = Blob.valueOf(JSON.serialize(dto));
    }

    private static Id parseIdFromUrl(String requestUri) {
        List<String> parts = requestUri.split('/');
        return (Id) parts[parts.size() - 1];
    }
}
