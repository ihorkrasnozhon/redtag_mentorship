/**
 * Response envelope (status/message/data) shared by the outbound callout
 * and the inbound REST resource.
 */
public class IntegrationAccountResponseDto {
    public Boolean success;
    public String message;
    public IntegrationAccountDto account;

    public static IntegrationAccountResponseDto ofSuccess(IntegrationAccountDto account) {
        IntegrationAccountResponseDto dto = new IntegrationAccountResponseDto();
        dto.success = true;
        dto.message = 'OK';
        dto.account = account;
        return dto;
    }

    public static IntegrationAccountResponseDto ofError(String message) {
        IntegrationAccountResponseDto dto = new IntegrationAccountResponseDto();
        dto.success = false;
        dto.message = message;
        return dto;
    }
}
