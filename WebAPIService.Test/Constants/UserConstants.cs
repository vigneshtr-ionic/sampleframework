using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace WebAPIService.Test.Constants
{
    public class UserConstants
    {
        public static readonly int VALID_LEANER_ID = 1722; // learner user sasol001 on LMSFORQA, is enrolled to few artefacts
        public static readonly int NOT_EXIST_LEANER_ID = 100000; // non-existant user Id
        public static readonly int VALID_DIRECT_MANAGER_ID = 1720;  // User sasot001, Direct Manager of sasol001
        public static readonly int VALID_INDIRECT_MANAGER_ID = 1721;  // User sasot002, Indirect Manager of sasol001
        public static readonly int VALID_SUPER_ADMIN_ID = 1; // Admin user LMSFORQAADMIN
        public static readonly int VALID_SUB_ADMIN_ID = 1737;  // Sub-admin user for salem, who has access to sasol001
        public static readonly int INVALID_LEANER_ID = 1723; // Another user sasol002 on LMSFORQA, who DOES NOT have access to sasol001
        public static readonly int INVALID_MANAGER_ID = 1736; // Another trainer sasot003 on LMSFORQA, who DOES NOT have access to sasol001
        public static readonly int INVALID_SUB_ADMIN_ID = 1738; // Sub-admin user for chennai, who DOES NOT have access to sasol001
        public static readonly int UN_USED_ACCOUNT_USER_ID = 4054; //unused account, not logged-in even once.
        public static readonly int MANAGER_WITH_REPORTEES_NOT_HAVING_BACKUP_MANAGERS = 6574; //user whose reportee dont have backup manager
        public static readonly int MANAGER_WITH_REPORTEES_HAVING_BACKUP_MANAGERS = 6576; //user whose reportee has backup manager
    }
}
