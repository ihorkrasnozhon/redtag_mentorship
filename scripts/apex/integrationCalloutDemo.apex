// Run with: SFDX: Execute Anonymous Apex with Editor Contents
// Will fail gracefully (returns an error DTO, doesn't throw) until a real
// Named Credential named "Integration_Demo_API" is configured - see
// IntegrationAccountCalloutService.ENDPOINT.

IntegrationAccountDto dto = new IntegrationAccountDto();
dto.name = 'Anonymous Apex Demo Account';

IntegrationAccountResponseDto response = IntegrationAccountCalloutService.sendAccount(dto);
System.debug('success: ' + response.success);
System.debug('message: ' + response.message);
