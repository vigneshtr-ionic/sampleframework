using System.Collections.Generic;
using WebApiService.AppClasses.Enums;

namespace WebApiService.Models
{
    public class WhatsAppNotificationRequest<T>
    {
        public List<T> whatsAppList { get; set; }

        public WhatsAppType whatsAppType { get; set; }
    }
}