using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using InstamojoAPI;
using Microsoft.Azure.Cosmos.Table;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Web;
using System.Web.Http;
using System.Web.Http.Description;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Payment;

namespace WebApiService.Controllers.Common
{
    [ApiExplorerSettings(IgnoreApi = true)]
    public class PaymentController : AppApiController
    {
        string clientId = CustomConfigurationProvider.AppSettings("InstaMojoClientId");
        string clientSecret = CustomConfigurationProvider.AppSettings("InstaMojoClientSecret");
        string endpoint = CustomConfigurationProvider.AppSettings("InstaMojoEndPoint");
        string authEndPoint = CustomConfigurationProvider.AppSettings("InstaMojoAuthEndPoint");
        string ordersTableName = "DisprzOrders";

        [HttpPost, Route("api/payment/redirecttopayment")]
        public HttpResponseMessage RedirectToPayment(InstaMojoPaymentRequest request)
        {
            string paymentUrl = GetInstaMojoRedirectUrl(request);
            if (!string.IsNullOrEmpty(paymentUrl))
            {
                return Request.CreateResponse(HttpStatusCode.OK, new { redirectUrl = paymentUrl });
            }
            else
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "Invalid input");
            }
        }
        [HttpGet, Route("api/payment/processinstamojoresponse")]
        public HttpResponseMessage ProcessInstaMojoResponse([FromUri] InstaMojoPaymentResponse paymentResponse)
        {
            string paymentStatus = "";
            Instamojo objClass = InstamojoImplementation.getApi(clientId, clientSecret, endpoint, authEndPoint);

            TableQuery tableQuery = new TableQuery().Where
                        (
                        TableQuery.CombineFilters
                        (
                            TableQuery.GenerateFilterCondition("PartitionKey", QueryComparisons.Equal, dbPointer.ToLower()),
                            TableOperators.And,
                            TableQuery.GenerateFilterCondition("RowKey", QueryComparisons.Equal, paymentResponse.transaction_id.Split('_')[1])
                        )
                       );
            var order = AzureTableStorageHelper.Query(ordersTableName, tableQuery);

            try
            {
                PaymentOrderDetailsResponse objPaymentRequestDetailsResponse = objClass.getPaymentOrderDetailsByTransactionId(paymentResponse.transaction_id);

                if (objPaymentRequestDetailsResponse.status == "completed")
                {
                    if (!order.Properties.Keys.Contains("OrderCompleted"))
                    {
                        order.Properties.Add("OrderCompleted", new EntityProperty(true));
                        AzureTableStorageHelper.InsertOrMergeData(order, ordersTableName);
                        DBEntityHelper.rechargeUserWallet((int)order.Properties["UserId"].Int32Value, (decimal)order.Properties["Amount"].DoubleValue, dbPointer);
                    }
                    paymentStatus = "success";
                }
                else
                {
                    paymentStatus = "error";
                }
            }
            catch (Exception ex)
            {
                paymentStatus = "error";
                LogHelper.logError("Error on ProcessInstaMojoResponse", ex, paymentResponse, dbPointer);
                order.Properties.Add("Exception", new EntityProperty(ex.ToString()));
                AzureTableStorageHelper.InsertOrMergeData(order, ordersTableName);
                if ((bool)order.Properties["isFromDevice"].BooleanValue)
                {
                    return Request.CreateResponse(HttpStatusCode.OK, new { status = paymentStatus, message = ex.ToString() });
                }
            }
            if ((bool)order.Properties["isFromDevice"].BooleanValue)
            {
                return Request.CreateResponse(HttpStatusCode.OK, new { status = paymentStatus, message = "Payment completed" });
            }

            var response = Request.CreateResponse(HttpStatusCode.Moved);
            string paymentUrl = $"{order.Properties["ReturnUrl"].StringValue}/{paymentStatus}";

            response.Headers.Location = new Uri(paymentUrl);
            return response;
        }
        #region "private methods"
        private string GetInstaMojoRedirectUrl(InstaMojoPaymentRequest paymentRequest)
        {
            try
            {
                var order = InsertOrderDetails("InstaMojo", paymentRequest);

                Instamojo objClass = InstamojoImplementation.getApi(clientId, clientSecret, endpoint, authEndPoint);

                string transactionId = $"{dbPointer.ToLower()}_{order.RowKey}";
                PaymentOrder objPaymentRequest = new PaymentOrder();

                //Required POST parameters
                objPaymentRequest.name = paymentRequest.Name;
                objPaymentRequest.email = paymentRequest.Email;
                objPaymentRequest.phone = paymentRequest.Phone;
                objPaymentRequest.amount = paymentRequest.Amount;
                objPaymentRequest.transaction_id = transactionId; // Unique Id to be provided

                objPaymentRequest.redirect_url = HttpContext.Current.Request.Url.AbsoluteUri.ToLower().Replace("redirecttopayment", "processinstamojoresponse");

                if (!objPaymentRequest.validate())
                {
                    CreatePaymentOrderResponse objPaymentResponse = objClass.createNewPaymentRequest(objPaymentRequest);
                    string paymentUrl = objPaymentResponse.payment_options.payment_url;
                    order.Properties.Add("TransactionId", new EntityProperty(transactionId));
                    order.Properties.Add("RedirectedToPaymemt", new EntityProperty(true));
                    order.Properties.Add("PaymentType", new EntityProperty(Convert.ToInt32(paymentRequest.PaymentType)));
                    order.Properties.Add("PaymentEntityId", new EntityProperty(paymentRequest.PaymentEntityId));
                    AzureTableStorageHelper.InsertOrMergeData(order, ordersTableName);

                    return paymentUrl;
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error on GetInstaMojoRedirectUrl", ex, paymentRequest, dbPointer);
            }

            return "";
        }
        private DynamicTableEntity InsertOrderDetails(string paymentGateway, InstaMojoPaymentRequest paymentRequest)
        {
            int transactionId = 0;

            TableQuery tableQuery = new TableQuery().Where
                (
                    TableQuery.GenerateFilterCondition("PartitionKey", QueryComparisons.Equal, dbPointer.ToLower())
                );
            List<DynamicTableEntity> orders = AzureTableStorageHelper.QueryList(ordersTableName, tableQuery);
            if (orders != null && orders.Count > 0)
            {
                transactionId = Convert.ToInt32(orders.OrderByDescending(obj => Convert.ToInt32(obj.RowKey)).First().RowKey) + 1;
            }
            else
            {
                transactionId = 1;
            }

            DynamicTableEntity order = new DynamicTableEntity(dbPointer.ToLower(), transactionId.ToString());
            IDictionary<string, EntityProperty> properties = new Dictionary<string, EntityProperty>();
            properties.Add("UserId", new EntityProperty(userId));
            properties.Add("PaymentGateway", new EntityProperty(paymentGateway));
            properties.Add("Amount", new EntityProperty(paymentRequest.Amount));
            properties.Add("isFromDevice", new EntityProperty(AppHelpers.isAPICallFromDevice(Request)));
            if (paymentRequest.PaymentType == PaymentType.WALLET)
            {
                properties.Add("ReturnUrl", new EntityProperty(paymentRequest.returnUrl));
            }
            order.Properties = properties;

            AzureTableStorageHelper.InsertOrMergeData(order, ordersTableName);
            return order;
        }
        #endregion
    }
}
