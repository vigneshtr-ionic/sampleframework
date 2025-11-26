import {combineReducers} from "redux";
import ProgramReducer from "./program/ProgramReducer";
import SkillReducer from "./skill/SkillReducer";
import {withSearchAndFilterReducer} from "./higherOrderReducer/searchAndFilter/withSearchAndFilterReducer";
import TRAINER_LIST_SCREEN_TYPE from "../../model/searchAndFilter/TrainerListScreenType";
import ModuleReducer from "./module/ModuleReducer";
import { DESTROY_CURRENT_SESSION_STORE } from "./rootActionTypes";
import GameinarReducer from "../../views/livev2/GameinarReducer"
import GameinarTranslationReducer from "../../views/livev2/GameinarTranslationReducer"
import MicroExperienceReducer from "./microExperience/MicroExperienceReducer";
import CertificateReducer from "../../views/corporate/certificates/CertificateReducer";
import impersonatedUserReducer from "./impersonatedUser";
import ContentGenerationReducer from "../../views/contentGeneration/redux/ContentGenerationReducer";
import learningProgressWidgetReducer from "./learningProgressWidget";

const appReducer = combineReducers({
    program: withSearchAndFilterReducer(TRAINER_LIST_SCREEN_TYPE.PROGRAM, ProgramReducer),
    skill: withSearchAndFilterReducer(TRAINER_LIST_SCREEN_TYPE.SKILL, SkillReducer),
    module: withSearchAndFilterReducer(TRAINER_LIST_SCREEN_TYPE.MODULE, ModuleReducer),
    microExperience: withSearchAndFilterReducer(TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES, MicroExperienceReducer),
    GameinarReducer,
    GameinarTranslationReducer,
    CertificateReducer,
    impersonatedUserReducer,
    ContentGenerationReducer,
    learningProgressWidgetReducer
});

const rootReducers = (state, action) => {
    // Clear all data in redux store to initial state.
    if (action.type === DESTROY_CURRENT_SESSION_STORE) {
        state = undefined;
    }

    return appReducer(state, action);
}

export default rootReducers;
