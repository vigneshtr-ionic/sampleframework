import React, {PropTypes} from "react";
import {connect} from "react-redux";
import withScrollList from "../../components/hoc/scrollbar/withScrollList";
import TRAINER_LIST_SCREEN_TYPE from "../../model/searchAndFilter/TrainerListScreenType";
import {
    setActiveModule,
    setRefreshModule,
    setModuleIdToRemove,
    setIsModuleDeleted
} from "../../redux/actions/module/ModuleActions";
import {setRefreshSkill} from "../../redux/actions/skill/SkillActions";

const ModuleListView = (props) => {
    const {
        programName,
        programId,
        skillId,
        skillName,
        user,
        userContext,
        modules,
        activeModule,
        programCategoryId
    } = props;
    const clearCacheOnSkillAndModuleListScreen = () => {
        props.setRefreshModule({
            refreshModule: true
        })
        props.setRefreshSkill({
            refreshSkill: true
        })
    }
    const onModuleDelete = moduleId => {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.deleteModuleInProgess")});
        const deleteModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/delete/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: () => {
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("skillDetailedView.moduleDeletionInProgressAlert")});
                let moduleDeleted = { deletedModuleId : moduleId};
                props.setIsModuleDeleted(moduleDeleted);
            }
        });
        deleteModuleOperation.submitRequest({
            errorHandler: (status, statusText, responseText) =>{
                var response = JSON.parse(responseText);
                if(response?.errorCode){
                    Skilltron.app.AppHelper.hideLoadingMask();
                    const moduleDeleteError = { moduleToRemove: moduleId, errorCode : response.errorCode};
                    props.setModuleIdToRemove(moduleDeleteError);
                }
            }
        });
    }

    const onModuleArchive = moduleId => {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.archiveModuleInProgess")});
        const archiveModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/archiveModules"),
            parameterString: JSON.stringify({moduleIds: [moduleId]}),
            callback: () => {
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("moduleDetailedView.moduleAnalytics.moduleArchiveBackgroundMsg")
                });
                clearCacheOnSkillAndModuleListScreen();
            }
        });
        archiveModuleOperation.submitRequest();
    }

    const onModuleMoved = () => {
        clearCacheOnSkillAndModuleListScreen();
    }

    const onModuleCopy = () => {
        clearCacheOnSkillAndModuleListScreen();
    }

    const setActiveModule = (module, index) => {
        clearCacheOnSkillAndModuleListScreen();
    }

    return <ul className="corp-program-list corp-skill-list modules-list">
        {modules.map((module, index) => {
            module.programId = programId;
            module.programName = programName;
            module.skillName = skillName;
            return (
                <SkilltronUI.view.skilldetail.ModuleRenderHelper
                    key={module.moduleId}
                    user={user}
                    userContext={userContext}
                    moduleData={new Skilltron.model.skill.SkillModule(module)}
                    skillId={skillId}
                    setActiveModule={setActiveModule}
                    itemIndex={index}
                    activeModule={activeModule}
                    isLoading={false}
                    onModuleDelete={onModuleDelete}
                    onModuleArchive={onModuleArchive}
                    onModuleCopy={onModuleCopy}
                    onModuleMoved={onModuleMoved}
                    programCategoryId={programCategoryId}
                />
            )
        })}
    </ul>
}

ModuleListView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    programName: PropTypes.string.isRequired,
    programId: PropTypes.number.isRequired,
    skillId: PropTypes.number.isRequired,
    skillName: PropTypes.string.isRequired,
    activeModule: PropTypes.object.isRequired,
}

ModuleListView.defaultProps = {
    activeModule: {}
}

const mapStateToProps = state => {
    const modules = state.module?.modules?.map((module) => {
        module = new Skilltron.model.skill.SkillModule(module)
        if (module?.discoverabilityData?.moduleTags) {
            module.discoverabilityData.moduleTags = module.discoverabilityData.moduleTags.map(moduleTag => {
                moduleTag.value = moduleTag.tagId;
                moduleTag.label = moduleTag.tagName;
                return moduleTag;
            });
        }
        return module;
    });
    return {...state.module, modules};
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
    setActiveModule: data => dispatch(setActiveModule(data)),
    setModuleIdToRemove: (data) => dispatch(setModuleIdToRemove(data)),
    setIsModuleDeleted: (data) => dispatch(setIsModuleDeleted(data))
})

export default connect(mapStateToProps, mapDispatchToProps)(withScrollList(ModuleListView, TRAINER_LIST_SCREEN_TYPE.MODULE));