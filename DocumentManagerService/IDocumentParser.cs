using System.ServiceModel;
using DocumentManagerService.Classes.Model;

namespace DocumentManagerService
{
    // NOTE: You can use the "Rename" command on the "Refactor" menu to change the interface name "IDocumentParser" in both code and config file together.
    [ServiceContract]
    public interface IDocumentParser
    {
        [OperationContract]
        bool startConverion(string queueid);

        [OperationContract]
        bool stopConversion(string queueId);

        [OperationContract]
        bool isPasswordProtected(Classes.Model.UploadedFileInfo fileInfo);

        [OperationContract]
        bool uploadToMediaServices(MediaInfo request);
    }
}
