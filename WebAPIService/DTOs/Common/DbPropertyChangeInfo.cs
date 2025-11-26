using System.Collections.Generic;
using System.Data.Entity;
using System;

namespace WebApiService.DTOs.Common
{
    /// <summary>
    /// Represents information about changes made to an entity.
    /// </summary>
    public class DbPropertyChangeInfo
    {
        /// <summary>
        /// Current state of the entity.
        /// </summary>
        /// <example>Added, Deleted, Modified</example>
        public EntityState CurrentState { get; set; }

        /// <summary>
        /// DB Type of the entity.
        /// </summary>
        public Type EntryEntityType { get; set; }

        /// <summary>
        /// Dictionary containing property names and their corresponding values.
        /// </summary>
        public Dictionary<string, object> PropertyValues { get; set; }
    }
}