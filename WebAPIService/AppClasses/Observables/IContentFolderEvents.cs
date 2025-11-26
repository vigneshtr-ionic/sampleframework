using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Observables
{
    interface IContentFolderEvents
    {
        /// <summary>
        /// Triggers event when a content folder is created
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <param name="contentFolderId"></param>
        /// <returns></returns>
        /// <returns></returns>
        void OnContentFolderCreate(string dbPointer, int contentFolderId);

        /// <summary>
        /// Triggers event when a content folder is updated
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <param name="contentFolderId"></param>
        /// <returns></returns>
        void OnContentFolderUpdate(string dbPointer, int contentFolderId);

        /// <summary>
        /// Triggers event when a content folder is deleted
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <param name="contentFolderId"></param>
        /// <returns></returns>
        void OnContentFolderDelete(string dbPointer, int contentFolderId);
    }
}