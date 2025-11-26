namespace WebApiService.DTOs.SSO
{
    public class ParsedToken
    {
        public string aud { get; set; }
        public string iss { get; set; }
        public string iat { get; set; }
        public string nbf { get; set; }
        public string exp { get; set; }
        public string ver { get; set; }
        public string tid { get; set; }
        public string oid { get; set; }
        public string upn { get; set; }
        public string puid { get; set; }
        public string sub { get; set; }
        public string given_name { get; set; }
        public string family_name { get; set; }
        public string name { get; set; }
        public string unique_name { get; set; }
        public string appid { get; set; }
    }
}