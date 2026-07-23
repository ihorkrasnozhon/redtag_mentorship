/**
 * Request envelope shared by the outbound callout and the inbound REST
 * resource - keeps the wire payload shape consistent both directions.
 */
public class IntegrationAccountRequestDto {
    public IntegrationAccountDto account;

    public IntegrationAccountRequestDto() {
    }

    public IntegrationAccountRequestDto(IntegrationAccountDto account) {
        this.account = account;
    }
}
