@IsTest
private class IntegrationAccountCalloutServiceTest {
    @IsTest
    static void sendAccount_parsesSuccessfulResponse() {
        Test.setMock(HttpCalloutMock.class, new IntegrationAccountCalloutMock());

        IntegrationAccountDto outboundDto = new IntegrationAccountDto();
        outboundDto.name = 'Acme Corp';

        Test.startTest();
        IntegrationAccountResponseDto result = IntegrationAccountCalloutService.sendAccount(outboundDto);
        Test.stopTest();

        Assert.isTrue(result.success, 'Expected the mocked callout to report success.');
        Assert.areEqual('Mocked Account', result.account.name, 'Response DTO should reflect the mocked payload.');
    }
}
