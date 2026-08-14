global class CasesResponseDTO {
    public String message;
    public List<String> successfulSalesIds = new List<String>();
    public Map<String, String> failedSalesIdsWithReason = new Map<String, String>();

    public CasesResponseDTO() {}

    public CasesResponseDTO(String message) {
        this.message = message;
    }
}