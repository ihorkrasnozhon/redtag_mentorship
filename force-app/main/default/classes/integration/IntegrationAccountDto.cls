/**
 * Plain data DTO for an Account, decoupled from the SObject shape so the
 * wire format can evolve independently of the schema. Shared by both the
 * outbound callout and the inbound REST resource.
 */
public class IntegrationAccountDto {
    public Id accountId;
    public String name;
    public String industry;
    public Decimal annualRevenue;

    public IntegrationAccountDto() {
    }

    public IntegrationAccountDto(Account acc) {
        this.accountId = acc.Id;
        this.name = acc.Name;
        this.industry = acc.Industry;
        this.annualRevenue = acc.AnnualRevenue;
    }

    public Account toSObject() {
        return new Account(Id = this.accountId, Name = this.name, Industry = this.industry, AnnualRevenue = this.annualRevenue);
    }
}
