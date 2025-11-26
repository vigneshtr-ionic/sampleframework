using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.LearnerWallet
{
    public class LearnerWalletDTO
    {
    }

    /// <summary>
    /// Wallet Budget Breakup
    /// </summary>
    public class WalletBudgetBreakUp
    {
        /// <summary>
        /// Module Type
        /// For Floating Cash this will be 0, and other will have valid positive integer
        /// </summary>
        public int moduleType { get; set; }
        /// <summary>
        /// Type name of the module (Terminology for own modules)
        /// </summary>
        public string moduleTypeName { get; set; }
        /// <summary>
        /// Partner Id
        /// For Floating Cash this will be 0, and other will have valid positive integer
        /// </summary>
        public int partnerId { get; set; }
        /// <summary>
        /// Partner Name
        /// This can be null
        /// </summary>
        public string partnerName { get; set; }
        /// <summary>
        /// Alloted Budget
        /// This will be the allotted amount for the particular Module Type
        /// </summary>
        public decimal allottedBudget { get; set; }
    }

    /// <summary>
    /// Module Type wise Costing and Reward
    /// </summary>
    public class ProviderModulePricing : WalletBudgetBreakUp
    {
        /// <summary>
        /// Module Id of the custom Priced module
        /// </summary>
        public int moduleId { get; set; }
        /// <summary>
        /// Cost of a module under a Provider/Module Type
        /// </summary>
        public decimal? costPerModule { get; set; }
        /// <summary>
        /// Completion reward point for module under a Provider/Module Type
        /// </summary>
        public decimal? completionReward { get; set; }
    }
   

    /// <summary>
    /// Currency Configuration
    /// </summary>
    public class CurrencyConfiguration
    {
        /// <summary>
        /// Currency Symbol
        /// </summary>
        public string currencySymbol { get; set; }

        /// <summary>
        /// Currency Name
        /// </summary>
        public string currencyName { get; set; }

        /// <summary>
        /// Currency Image
        /// </summary>
        public string currencyImage { get; set; }
    }

    public class LearningWalletConfiguration
    {
        public bool enabled { get; set; }
        public CurrencyConfiguration currencyConfiguration { get; set; }
    }


    /// <summary>
    /// DTO to define properties for Learner Learning wallet 
    /// </summary>
    public class LearnerLearingWalletDTO
    {
        /// <summary>
        /// Opening Balance allcated for Learner
        /// </summary>
        public decimal openingBalance { get; set; }
        /// <summary>
        /// Sum of all rewards and recharges
        /// </summary>
        public decimal credits { get; set; }
        /// <summary>
        /// Sum of all Module enrollment costs
        /// </summary>
        public decimal debit { get; set; }
        /// <summary>
        /// ((openingBalance + Credits) - Cost of enrollments)
        /// </summary>
        public decimal closingBalance { get; set; }
        /// <summary>
        /// First Transaction date to Restrict the date time selection in Client side
        /// </summary>
        public DateTime? firstTransactionDate { get; set; }
    }

    /// <summary>
    /// DTO for records of a particular month
    /// </summary>
    public class MonthlyLearningWalletReport
    {
        /// <summary>
        /// Date (Start of the month)
        /// </summary>
        public DateTime dateOfMonth { get; set; }
        /// <summary>
        /// Total balance on the month
        /// </summary>
        public decimal totalBalance { get; set; }
        /// <summary>
        /// Total credits Recharge + Rewards
        /// </summary>
        public decimal totalCredits { get; set; }
        /// <summary>
        /// Enrollments done on the month
        /// </summary>
        public List<ModuleEnrollmentRecord> moduleEnrollmentRecords { get; set; } = new List<ModuleEnrollmentRecord>();
    }

    /// <summary>
    /// DTO of a single enrollment record
    /// </summary>
    public class ModuleEnrollmentRecord
    {
        /// <summary>
        /// Enrolled module Id
        /// </summary>
        public int moduleId { get; set; }
        /// <summary>
        /// Enrolled module Name
        /// </summary>
        public string moduleName { get; set; }
        /// <summary>
        /// Type of the module
        /// </summary>
        public int moduleType { get; set; }
        /// <summary>
        /// Image url of the module
        /// </summary>
        public string moduleImage { get; set; }
        /// <summary>
        /// Provider type of the Module
        /// </summary>
        public string providerTypeName { get; set; }
        /// <summary>
        /// State of the learner
        /// </summary>
        public bool isComplete { get; set; }
        /// <summary>
        /// Cost of the module
        /// </summary>
        public decimal enrollmentCost { get; set; }
        /// <summary>
        /// Transaction Date
        /// </summary>
        public DateTime enrolledOn { get; set; }
        /// <summary>
        /// Reward points earned by completion
        /// </summary>
        public decimal rewardPoint { get; set; }
    }

    public class UserBudgetAllocation
    {
        /// <summary>
        /// Represents the User to be allocated
        /// </summary>
        public int userId { get; set; }
        /// <summary>
        /// Represents the amount to be allocated
        /// </summary>
        public decimal allocatedAmount { get; set; }
    }

    public class UserBudgetAllocationRequest
    {
        public List<UserBudgetAllocation> allocations { get; set; }
    }
}