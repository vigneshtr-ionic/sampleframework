using DisprzEncoding;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Helpers
{
    public static class EncodingHelper
    {
        static IEncodingHelper _encodingHelper;
        static EncodingHelper()
        {
            _encodingHelper = new Base99EncodingHelper();
        }
        public static string Encode(string plainText)
        {
            return _encodingHelper.Encode(plainText);
        }
        public static string Decode(string encodedText)
        {
            return _encodingHelper.Decode(encodedText);
        }
        public static Dictionary<string, string> EncodeList(List<string> plainTexts)
        {
            return _encodingHelper.EncodeList(plainTexts);
        }
        public static Dictionary<string, string> DecodeList(List<string> encodedTexts)
        {
            return _encodingHelper.DecodeList(encodedTexts);
        }
    }
}