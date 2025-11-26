import TRAINER_LIST_SCREEN_TYPE from "../model/searchAndFilter/TrainerListScreenType";
import {LoadingState} from "../model/enum/LoadingState";
import SORT_TYPE from "../model/searchAndFilter/SortType";

class ListWithFilterHelper {
    static canCreate = (screen, user, isProgramEditable, isSkillEditable) => {
        switch (screen) {
            case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
                return user.canAddPrograms();
            case TRAINER_LIST_SCREEN_TYPE.SKILL:
                return isProgramEditable && user.canAddSubjects();
            case TRAINER_LIST_SCREEN_TYPE.MODULE:
                return isSkillEditable && user.canAddSelfPacedModules() || user.canScheduleLiveModules() || user.canAddMoocModules() || user.canAddClassroomModules();
            case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
                return true;
        }
    }

    static createButtonText = (screen) => {
        switch (screen) {
            case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
                return S.getLocaleText("programsView.creation.createNewProgram");
            case TRAINER_LIST_SCREEN_TYPE.SKILL:
                return S.getLocaleText("skillsView.listing.createNewSkill");
            case TRAINER_LIST_SCREEN_TYPE.MODULE:
                return S.getLocaleText("skillDetailedView.listing.createNewModule");
            case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
                return S.getLocaleText("microExperiences.createNew");
        }
    }

    static creationCallback = (screen, props) => {
        switch (screen) {
            case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
                return () => {
                    props.setRefreshProgram({refreshProgram: false});
                    props.enterProgramAddition();
                }

            case TRAINER_LIST_SCREEN_TYPE.SKILL:
                return () => {
                    props.enterSkillAddition();
                }

            case TRAINER_LIST_SCREEN_TYPE.MODULE:
                return () => {
                    const param = {
                        skillId: props.skillId,
                        skillName: props.skillName,
                        programId: props.programId,
                        programName: props.programName,
                        programCategoryId: props.programCategoryId,
                        skillPermissions: props.user.skillPermissions
                    };
                    const meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
                    Skilltron.app.AppHelper.navigateToUrl("/t/moduleTypeSelectorView/{0}".format(meta));
                }
            case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
                return () => {
                    Skilltron.app.AppHelper.navigateToUrl("/t/microExperiences/typeSelection")
                }
        }
    }

    static getNameOptions = (sortByValue) => {
        const ascendingOrderOption = {
            label: S.getLocaleText("trainerView.sortOptions.nameAtoZLabel"),
            value: SORT_TYPE.NAME_ASCENDING_ORDER
        }

        const descendingOrderOption = {
            label: S.getLocaleText("trainerView.sortOptions.nameZtoALabel"),
            value: SORT_TYPE.NAME_DESCENDING_ORDER
        };

        switch (sortByValue) {
            case SORT_TYPE.NAME_ASCENDING_ORDER:
                return [descendingOrderOption];
            case SORT_TYPE.NAME_DESCENDING_ORDER:
                return [ascendingOrderOption];
            default:
                return [ascendingOrderOption, descendingOrderOption];
        }
    }

    static getSortByOptions = (screen, sortByValue) => {
        const defaultOption = {
            label: S.getLocaleText("trainerView.sortOptions.recentLabel"),
            value: SORT_TYPE.RECENT
        }
        let nameOptions = this.getNameOptions(sortByValue);
        switch (screen) {
            case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
                return [defaultOption, ...nameOptions];
            case TRAINER_LIST_SCREEN_TYPE.SKILL:
                return [defaultOption, ...nameOptions, ...this.getSkillSortByOptions(sortByValue)]
            case TRAINER_LIST_SCREEN_TYPE.MODULE:
                return [defaultOption, ...nameOptions, ...this.getModuleSortByOptions(sortByValue)]
            case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
                return [defaultOption, ...nameOptions];
        }
    };

    static getSkillSortByOptions = (sortByValue) => {
        const learnerCountOption = sortByValue === SORT_TYPE.LEARNERS_COUNT_ASCENDING_ORDER ?
            {
                label: S.getLocaleText("trainerView.sortOptions.learners9to1Label"),
                value: SORT_TYPE.LEARNERS_COUNT_DESCENDING_ORDER
            }
            : {
                label: S.getLocaleText("trainerView.sortOptions.learners1to9Label"),
                value: SORT_TYPE.LEARNERS_COUNT_ASCENDING_ORDER
            }

        const moduleCountOption = sortByValue === SORT_TYPE.MODULES_COUNT_ASCENDING_ORDER ? {
                label: S.getLocaleText("trainerView.sortOptions.modules9to1Label"),
                value: SORT_TYPE.MODULES_COUNT_DESCENDING_ORDER
            }
            : {
                label: S.getLocaleText("trainerView.sortOptions.modules1to9Label"),
                value: SORT_TYPE.MODULES_COUNT_ASCENDING_ORDER
            };

        return [learnerCountOption, moduleCountOption];
    }

    static getModuleSortByOptions = (sortByValue) => {
        const moduleStateOption = sortByValue === SORT_TYPE.MODULE_STATE_ASCENDING_ORDER ? {
                label: S.getLocaleText("trainerView.sortOptions.moduleState"),
                value: SORT_TYPE.MODULE_STATE_DESCENDING_ORDER
            }
            : {
                label: S.getLocaleText("trainerView.sortOptions.moduleState"),
                value: SORT_TYPE.MODULE_STATE_ASCENDING_ORDER
            }

        const moduleTypeOption = sortByValue === SORT_TYPE.MODULE_TYPE_ASCENDING_ORDER ? {
                label: S.getLocaleText("trainerView.sortOptions.moduleType"),
                value: SORT_TYPE.MODULE_TYPE_DESCENDING_ORDER
            }
            : {
                label: S.getLocaleText("trainerView.sortOptions.moduleType"),
                value: SORT_TYPE.MODULE_TYPE_ASCENDING_ORDER
            };

        return [moduleStateOption, moduleTypeOption];
    }

    static getListItemParams = (screen) => {
        const isProgram = screen === TRAINER_LIST_SCREEN_TYPE.PROGRAM
        const cardWidth = 238;
        const horizontalPadding = 16;
        const cardHeight = isProgram ? 340 : 310; // Update .corp-card-transition-container CSS in _CorporateModulesView.scss if changed
        const verticalPadding = 20;
        const headerHeight = 0; // Not sure why this needed, so setting it to zero right now.
        return {
            listItemWidth: cardWidth + horizontalPadding,
            listItemHeight: cardHeight + verticalPadding,
            listTop: headerHeight
        };
    }

    static getLoadingState = (list, fromSearch) => {
        if (list.length === 0) {
            return fromSearch ?
                LoadingState.FETCHED_AND_AVAILABLE
                : LoadingState.FETCHED_BUT_EMPTY;
        }
        return LoadingState.FETCHED_AND_AVAILABLE;
    }

    static getDefaultSortByPreference = (screen, userPreference) => {
        switch (screen) {
            case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
                return userPreference.getTrainerProgramsSortBy();
            case TRAINER_LIST_SCREEN_TYPE.SKILL:
                return userPreference.setTrainerSkillsSortBy();
            case TRAINER_LIST_SCREEN_TYPE.MODULE:
                return userPreference.getTrainerModulesSortBy()
            case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
                return userPreference.getTrainerMicroServicesSortBy()
        }
    }

    static getSearchPlaceholderText = (screen) => {
        switch (screen) {
            case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
                return S.getLocaleText("programsView.listing.searchResult.SearchForProgram");
            case TRAINER_LIST_SCREEN_TYPE.SKILL:
                return S.getLocaleText("skillsView.listing.searchResult.SearchForskill");
            case TRAINER_LIST_SCREEN_TYPE.MODULE:
                return S.getLocaleText("skillDetailedView.listing.searchResult.SearchFormodule");
            case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
                return S.getLocaleText("microExperiences.searchMicroExperiences");
        }
    }

    static getRefreshState = (screen) => {
        switch (screen) {
            case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
                return {refreshProgram: false}
            case TRAINER_LIST_SCREEN_TYPE.SKILL:
                return {refreshSkill: false}
            case TRAINER_LIST_SCREEN_TYPE.MODULE:
                return {refreshModule: false}
            case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
                return {refreshMicroExperience: false}
        }
    }
}

export default ListWithFilterHelper;
