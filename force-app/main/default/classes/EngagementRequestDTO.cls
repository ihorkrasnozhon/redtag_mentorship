public class EngagementRequestDTO {
    public String Name;
    public Decimal Flow_Created_Accounts_Count;
    public Decimal Total_Accounts_Count;

    public EngagementRequestDTO(Engagement__c eng) {
        this.Name = eng.Name;
        this.Flow_Created_Accounts_Count = eng.Flow_Created_Accounts_Count__c;
        this.Total_Accounts_Count = eng.Total_Accounts_Count__c;
    }
}