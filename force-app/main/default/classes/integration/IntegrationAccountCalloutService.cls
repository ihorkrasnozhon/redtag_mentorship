/**
 * Outbound HTTP callout example. In a real org, ENDPOINT would be
 * `callout:Some_Named_Credential/accounts` so the Named Credential handles
 * auth/endpoint outside of code - hardcoded here only so this class
 * compiles and is testable without any extra org setup.
 */
public with sharing class IntegrationAccountCalloutService {
    private static final String ENDPOINT = 'callout:Integration_Demo_API/accounts';

    public static IntegrationAccountResponseDto sendAccount(IntegrationAccountDto accountDto) {
        IntegrationAccountRequestDto requestDto = new IntegrationAccountRequestDto(accountDto);

        HttpRequest request = new HttpRequest();
        request.setEndpoint(ENDPOINT);
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setBody(JSON.serialize(requestDto));

        try {
            HttpResponse response = new Http().send(request);
            if (response.getStatusCode() == 200) {
                return (IntegrationAccountResponseDto) JSON.deserialize(response.getBody(), IntegrationAccountResponseDto.class);
            }
            return IntegrationAccountResponseDto.ofError('Unexpected status code: ' + response.getStatusCode());
        } catch (CalloutException e) {
            System.debug('IntegrationAccountCalloutService callout failed: ' + e.getMessage());
            return IntegrationAccountResponseDto.ofError(e.getMessage());
        }
    }
}
