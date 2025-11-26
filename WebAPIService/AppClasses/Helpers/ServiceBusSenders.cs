using Azure.Messaging.ServiceBus;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Helpers
{
    public static class ServiceBusSenders
    {
        public static ServiceBusSender _activitycompletionSender;
        public static ServiceBusSender _selfpacedprogressrecomputeSender;
        public static ServiceBusSender _attachmentsdownloadqueueSender;
        public static ServiceBusSender _modulearchivalSender;
        public static ServiceBusSender _assignJourneyToUser;
        public static ServiceBusSender _typeformSyncSender;
        public static ServiceBusSender _iltSessionStartSender;
        public static ServiceBusSender _certificateCreationSender;

        public static ServiceBusSender ActivityCompletionSender
        {
            get
            {
                if (_activitycompletionSender == null)
                {
                    _activitycompletionSender = ServiceBusHelper._client.CreateSender("activitycompletion");
                }
                return _activitycompletionSender;
            }
        }

        public static ServiceBusSender SelfPacedProgressRecomputeSender
        {
            get
            {
                if (_selfpacedprogressrecomputeSender == null)
                {
                    _selfpacedprogressrecomputeSender = ServiceBusHelper._client.CreateSender("selfpacedprogressrecompute");
                }
                return _selfpacedprogressrecomputeSender;
            }
        }

        public static ServiceBusSender AttachmentsDownloadSender
        {
            get
            {
                if (_attachmentsdownloadqueueSender == null)
                {
                    _attachmentsdownloadqueueSender = ServiceBusHelper._client.CreateSender("attachmentsdownloadqueue");
                }
                return _attachmentsdownloadqueueSender;
            }
        }

        public static ServiceBusSender ModuleArchiveSender
        {
            get
            {
                if (_modulearchivalSender == null)
                {
                    _modulearchivalSender = ServiceBusHelper._client.CreateSender("modulearchival");
                }
                return _modulearchivalSender;
            }
        }

        public static ServiceBusSender TypeformSyncSender
        {
            get
            {
                if (_typeformSyncSender == null)
                {
                    _typeformSyncSender = ServiceBusHelper._client.CreateSender("typeformevaluationsync");
                }
                return _typeformSyncSender;
            }
        }

        public static ServiceBusSender AssignJourneyToUser
        {
            get
            {
                if (_assignJourneyToUser == null)
                {
                    _assignJourneyToUser = ServiceBusHelper._client.CreateSender("assignusertojourney");
                }
                return _assignJourneyToUser;
            }
        }
        public static ServiceBusSender ILTLiveSessionStarted
        {
            get
            {
                if (_iltSessionStartSender == null)
                {
                    _iltSessionStartSender = ServiceBusHelper._client.CreateSender("iltlivesessionstarted");
                }
                return _iltSessionStartSender;
            }
        }

        public static ServiceBusSender CertificateCreationSender
        {
            get
            {
                if (_certificateCreationSender == null)
                {
                    _certificateCreationSender = ServiceBusHelper._client.CreateSender("certificateaddedforuser");
                }
                return _certificateCreationSender;
            }
        }
    }
}