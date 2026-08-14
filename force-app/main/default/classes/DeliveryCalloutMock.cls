@isTest
public class DeliveryCalloutMock implements HttpCalloutMock {
    private Integer status;

    public DeliveryCalloutMock(Integer status) {
        this.status = status;
    }

    public HttpResponse respond(HttpRequest req) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(this.status);
        res.setHeader('Content-Type', 'application/json');

        if (this.status == 200) {
            List<DeliveryRequestDTO> requestList = (List<DeliveryRequestDTO>) JSON.deserialize(
                req.getBody(), 
                List<DeliveryRequestDTO>.class
            );

            DeliveryResponseDTO respDto = new DeliveryResponseDTO();
            for (DeliveryRequestDTO dto : requestList) {
                respDto.successfulSalesIds.add(dto.salesCaseId);
            }
            res.setBody(JSON.serialize(respDto));
        } else {
            res.setBody('{"error": "Server Error"}');
        }

        return res;
    }
}