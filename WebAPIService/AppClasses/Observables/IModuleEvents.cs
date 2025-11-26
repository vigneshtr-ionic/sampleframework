using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DbModels;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Observables
{
    interface IModuleEvents
    {
        void onModuleCreate(string dbPointer, int moduleId);
        void onModuleUpdate(string dbPointer, int moduleId);
        void onModuleBulkUpdate(string dbPointer, IEnumerable<int> moduleIds);
        void onModuleDelete(string dbPointer, int moduleId);
        void onModuleMove(string dbPointer, int moduleId);
        void onBeforeModuleDelete(string dbPointer, int moduleId);
        void onBeforeModuleBulkDelete(string dbPointer, IEnumerable<int> moduleIds);
    }
}
