/**
 * HttpCalloutMock for IntegrationAccountCalloutService - lets the callout be
 * unit tested without a real endpoint. @IsTest-only, so it can't be
 * referenced from non-test code.
 */
@IsTest
public class IntegrationAccountCalloutMock implements HttpCalloutMock {
    public HttpResponse respond(HttpRequest request) {
        IntegrationAccountDto mockedAccount = new IntegrationAccountDto();
        mockedAccount.accountId = '001000000000001AAA';
        mockedAccount.name = 'Mocked Account';

        IntegrationAccountResponseDto responseDto = IntegrationAccountResponseDto.ofSuccess(mockedAccount);

        HttpResponse response = new HttpResponse();
        response.setStatusCode(200);
        response.setHeader('Content-Type', 'application/json');
        response.setBody(JSON.serialize(responseDto));
        return response;
    }
}
