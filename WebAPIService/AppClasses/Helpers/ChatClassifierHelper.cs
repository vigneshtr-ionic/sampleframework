using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Threading;
using System.Threading.Tasks;
using System.Web;
using WebApiService.DTOs.K12;

namespace WebApiService.AppClasses.Helpers
{
    public class ChatClassifierHelper
    {

        public async Task<List<ChatClassificaiton>> Classify(EndOfClassEmailModel model)
        {
            var messages = new List<string>();

            var chatClassification = new List<ChatClassificaiton>();

            if (model.noOfChatMessages > 0)
            {
                messages = model.chatMessages.Select(s => s.message.Replace("\n", "  ").Replace("\r", "  ")).ToList();
            }
            else
            {
                return chatClassification;
            }

            messages.Insert(0, "message");
            var uniqueId = Guid.NewGuid().ToString();
            var tempFilePath = Path.GetTempPath() + string.Format(@"{0}.csv", uniqueId);
            var inputFile = string.Format("chatClassification\\{0}\\{1}.csv", DateTime.Today.ToString("yyyy-MM-dd"), uniqueId);
            var outputFile = string.Format("chatClassification\\{0}\\{1}_output.csv", DateTime.Today.ToString("yyyy-MM-dd"), uniqueId);

            File.WriteAllLines(tempFilePath, messages.ToArray());
            Stream stream = new FileStream(tempFilePath, FileMode.Open);

            const string apiKey = "ykkLJBPduq/l4PlqNfKSid2ammK/7+Iemu1rvUuU1bon3o7MNAt9H4BA86iKLwuaXbx8N6Ilylh1ZENUz6Tckw=="; // Replace this with the API key for the web service
            const string BaseUrl = "https://ussouthcentral.services.azureml.net/workspaces/ace731127d7145de9fe6986f1f3ed128/services/25890db652a64d9c924fefad59b24ef3/jobs";


            AppHelpers.getIoHelper().saveFile(inputFile, stream, "text/csv", false);


            var StorageContainerName = CustomConfigurationProvider.AppSettings("publicContainer");
            var storageConnectionString = CustomConfigurationProvider.AppSettings("StorageConnectionString");

            using (HttpClient client = new HttpClient())
            {
                var request = new BatchExecutionRequest()
                {
                    Inputs = new Dictionary<string, AzureBlobDataReference>() {
                        {
                            "Input",
                             new AzureBlobDataReference()
                             {
                                 ConnectionString = storageConnectionString,
                                 RelativeLocation = string.Format("{0}/{1}", StorageContainerName,inputFile)
                             }
                        },
                    },

                    Outputs = new Dictionary<string, AzureBlobDataReference>() {
                        {
                            "Output",
                            new AzureBlobDataReference()
                            {
                                ConnectionString = storageConnectionString,
                                RelativeLocation = string.Format("{0}/{1}", StorageContainerName,outputFile) /*Replace this with the location you would like to use for your output file, and valid file extension (usually .csv for scoring results, or .ilearner for trained models)*/
                            }
                        },
                    },

                    GlobalParameters = new Dictionary<string, string>()
                    {
                    }
                };

                client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", apiKey);

                // submit the job
                var response = await client.PostAsJsonAsync(BaseUrl + "?api-version=2.0", request);

                if (!response.IsSuccessStatusCode)
                {
                    return chatClassification;
                }

                string jobId = await response.Content.ReadAsAsync<string>();

                // start the job
                response = await client.PostAsync(BaseUrl + "/" + jobId + "/start?api-version=2.0", null);
                if (!response.IsSuccessStatusCode)
                {
                    return chatClassification;
                }

                string jobLocation = BaseUrl + "/" + jobId + "?api-version=2.0";
                bool done = false;
                bool isSuccess = false;
                while (!done)
                {
                    response = await client.GetAsync(jobLocation);
                    if (!response.IsSuccessStatusCode)
                    {
                        return chatClassification;
                    }

                    BatchScoreStatus status = await response.Content.ReadAsAsync<BatchScoreStatus>();

                    switch (status.StatusCode)
                    {
                        case BatchScoreStatusCode.NotStarted:
                            break;
                        case BatchScoreStatusCode.Running:
                            break;
                        case BatchScoreStatusCode.Failed:
                            done = true;
                            break;
                        case BatchScoreStatusCode.Cancelled:
                            done = true;
                            break;
                        case BatchScoreStatusCode.Finished:
                            done = true;
                            isSuccess = true;
                            break;
                    }

                    if (!done)
                    {
                        Thread.Sleep(1000); // Wait one second
                    }
                }

                if (isSuccess)
                {
                    var outputStream = AppHelpers.getIoHelper().getFileAsStream(outputFile, "", false);
                    var outputTempPath = tempFilePath.Replace(".csv", "_output.csv");
                    using (var fileStream = File.Create(outputTempPath))
                    {
                        outputStream.Seek(0, SeekOrigin.Begin);
                        outputStream.CopyTo(fileStream);
                    }

                    var classification = File.ReadAllLines(outputTempPath);
                    for (int i = 0; i < model.chatMessages.Count; i++)
                    {
                        chatClassification.Add(new ChatClassificaiton()
                        {
                            timeStamp = model.chatMessages[i].timeStamp,
                            message = messages[i + 1],
                            category = classification[i + 1]
                        });
                    }
                }
            }

            return chatClassification;
        }
    }
    public class AzureBlobDataReference
    {
        // Storage connection string used for regular blobs. It has the following format:
        // DefaultEndpointsProtocol=https;AccountName=ACCOUNT_NAME;AccountKey=ACCOUNT_KEY
        // It's not used for shared access signature blobs.
        public string ConnectionString { get; set; }

        // Relative uri for the blob, used for regular blobs as well as shared access
        // signature blobs.
        public string RelativeLocation { get; set; }

        // Base url, only used for shared access signature blobs.
        public string BaseLocation { get; set; }

        // Shared access signature, only used for shared access signature blobs.
        public string SasBlobToken { get; set; }
    }

    public enum BatchScoreStatusCode
    {
        NotStarted,
        Running,
        Failed,
        Cancelled,
        Finished
    }

    public class BatchScoreStatus
    {
        // Status code for the batch scoring job
        public BatchScoreStatusCode StatusCode { get; set; }

        // Locations for the potential multiple batch scoring outputs
        public IDictionary<string, AzureBlobDataReference> Results { get; set; }

        // Error details, if any
        public string Details { get; set; }
    }

    public class BatchExecutionRequest
    {

        public IDictionary<string, AzureBlobDataReference> Inputs { get; set; }

        public IDictionary<string, string> GlobalParameters { get; set; }

        // Locations for the potential multiple batch scoring outputs
        public IDictionary<string, AzureBlobDataReference> Outputs { get; set; }
    }

    public class ChatClassificaiton
    {
        public string message { get; set; }
        public string category { get; set; }

        public DateTime timeStamp { get; set; }
    }
}