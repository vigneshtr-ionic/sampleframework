import React, {PropTypes} from "react";
import {connect} from "react-redux";
import withScrollList from "../../../components/hoc/scrollbar/withScrollList";
import TRAINER_LIST_SCREEN_TYPE from "../../../model/searchAndFilter/TrainerListScreenType";
import MicroExperienceItem from "./MicroExperienceItem";

const MicroExperienceListView = (props) => {
    const {microExperiences, user, userContext} = props;

    return <ul className="corp-program-list corp-skill-list modules-list">
        {microExperiences.map((microExperience, index) =>
            <MicroExperienceItem key={index}
                                 user={user}
                                 userContext={userContext}
                                 microExperience={new Skilltron.model.Ojt(microExperience)}/>)
        }
    </ul>
}

MicroExperienceListView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number,
}

MicroExperienceListView.defaultProps = {}

const mapStateToProps = state => {
    return state.microExperience;
}

export default connect(mapStateToProps, null)(withScrollList(MicroExperienceListView, TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES));
