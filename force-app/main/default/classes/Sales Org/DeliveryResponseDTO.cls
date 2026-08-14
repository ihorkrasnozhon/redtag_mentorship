public class DeliveryResponseDTO {
        public String message;
        public List<String> successfulSalesIds;
        public Map<String, String> failedSalesIdsWithReason;

        public DeliveryResponseDTO() {
            this.successfulSalesIds = new List<String>();
            this.failedSalesIdsWithReason = new Map<String, String>();
        }
    }