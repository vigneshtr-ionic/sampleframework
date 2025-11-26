using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Net;
using System.Web;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.SSO;
using Xunit;

namespace WebAPIService.Test.AppClasses.Helpers
{
    public class AppHelpersTest
    {
        [Fact]
        public void Get_Chunks_From_InputListSize_SameAs_ChunkSize()
        {
            List<int> inputList = new List<int> { 1, 2, 3 };
            List<List<int>> chunks = AppHelpers.ListPartitionToChunks(inputList, 3);

            List<List<int>> outputChunk = new List<List<int>>
            {
                new List<int> { 1, 2, 3 }
            };

            Assert.Equal(chunks, outputChunk);
        }
        [Fact]
        public void Get_Chunks_From_InputListSize_LesserThan_ChunkSize()
        {
            List<int> inputList = new List<int> { 1, 2 };
            List<List<int>> chunks = AppHelpers.ListPartitionToChunks(inputList, 3);

            List<List<int>> outputChunk = new List<List<int>>
            {
                new List<int> { 1, 2 }
            };

            Assert.Equal(chunks, outputChunk);
        }
        [Fact]
        public void Get_Chunks_From_InputListSize_GreaterThan_ChunkSize()
        {
            List<int> inputList = new List<int> { 1, 2, 3, 4, 5, 6, 7, 8 };
            List<List<int>> chunks = AppHelpers.ListPartitionToChunks(inputList, 3);

            List<List<int>> outputChunk = new List<List<int>>
            {
                new List<int> { 1, 2, 3 },
                new List<int> { 4, 5, 6 },
                new List<int> { 7, 8 }
            };

            Assert.Equal(chunks, outputChunk);
        }
        [Fact]
        public void Get_Chunks_From_InputList_When_Empty()
        {
            List<string> inputList = new List<string> { };
            List<List<string>> chunks = AppHelpers.ListPartitionToChunks(inputList, 3);

            List<List<string>> outputChunk = new List<List<string>> { };

            Assert.Equal(chunks, outputChunk);
        }
        [Fact]
        public void Get_Chunks_From_InputList_When_Null()
        {
            List<string> inputList = null;
            List<List<string>> chunks = AppHelpers.ListPartitionToChunks(inputList, 3);

            Assert.Null(chunks);
        }

        [Fact]
        public void Get_doHiveAESCBCEncryption()
        {
            var moocCourse = new { 
                Course_Url = "https://dev-hive.fractal.ai/auth/disprz/index.php?Secretkey=f822a1c3e930640852dfaa9e9e68f7652&iv=8654343265096793&key=4738934srpqedw", 
                Partner_Course_ID = "C_1058" 
                };
            
            var user = new MinimalisticUser()
            {
                UserName = "malcom.d@disprz.com",
                Email = "malcom.d@disprz.com",
                FirstName = "malcom",
                LastName = "d"
            };
            
            Uri uri = new Uri(moocCourse.Course_Url);
            var querystring = HttpUtility.ParseQueryString(uri.Query);
            string key = querystring.Get("key");
            string iv = querystring.Get("iv");
            querystring.Remove("key");
            querystring.Remove("iv");

            var token = AppHelpers.doHiveAESCBCEncryption(
                                                          $"{user.UserName},{user.FirstName},{(string.IsNullOrEmpty(user.LastName) ? "-" : user.LastName)},{user.Email},{moocCourse.Partner_Course_ID},{DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()}",
                                                          key,
                                                          iv
                                                          );
            Assert.NotEmpty(token);

        }
    }
}
