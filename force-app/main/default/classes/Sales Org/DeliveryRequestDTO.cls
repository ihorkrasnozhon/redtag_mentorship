public class DeliveryRequestDTO {
    public String salesCaseId;
    public String subject;
    public String description;
    public String priority;

    public DeliveryRequestDTO(Case c) {
        this.salesCaseId = c.Id;
        this.subject = c.Subject;
        this.description = c.Description;
        this.priority = c.Priority;
    }
}