using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace WebApiService.AppClasses.Observables
{
    interface IUserEvents
    {
        void onArtifactView(int userId, string dbPointer, object eventData);
        Task onArtifactComplete(int userId, string dbPointer, string artifactId, object eventData);
        Task onModuleEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData);
        Task onModuleUnEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData);
        void onModuleView(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData);
        Task onModuleComplete(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData);
        Task onModuleProgress(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData);
    }
}
