using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.SpeechServices;

namespace WebApiService.AppClasses.SpeechServices
{
    public interface ISpeechServices
    {
        dynamic convertTextToSpeech(TextToSpeechRequest textToSpeechRequest,string dbPointer);
    }
}
