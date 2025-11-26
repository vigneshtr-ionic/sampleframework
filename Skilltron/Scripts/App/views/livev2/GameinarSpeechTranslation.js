import React, { Component } from 'react'
import { connect } from 'react-redux'
import { translationReceived } from './GameinarActions';
import { getInitials } from '../../helpers/CommonHelper';
export class GameinarSpeechTranslation extends Component {

    transcriptData = (transcript) => {
        const { displayName, isInstructor, content } = transcript;
        return <div className={"content-wrapper"}>
            <div className='content' >
                <div className={"username"}>
                    {displayName}
                    {isInstructor &&
                        <span className={"facilitator-badge"}>
                            {S.getLocaleText("skillDetailedView.listing.liveModuleOperations.gameinarFacilitatior")}
                        </span>
                    }
                </div>
                {content}
            </div>
        </div>
    }

    renderConversation = (conversation) => {
        const { displayName, bgColor } = conversation;
        const initials = getInitials(displayName);
        const profileStyles = { backgroundColor: bgColor };
       return <div className='speehtext'>
            <div className={"profile-alias"}
                style={profileStyles}>
                {initials}
            </div>
            {this.transcriptData(conversation)}
        </div>
    }
    render() {
        const { isTranslationEnabled, isCaptionEnabled, conversations ,isMinimized } = this.props;
        if (isTranslationEnabled && isCaptionEnabled && isMinimized) {
            return <div className='speechconversation'>
                {conversations.map(this.renderConversation)}
            </div>
        }
        return null;
    }
}


const mapStateToProps = (state) => {
    return {
        conversations: state.GameinarTranslationReducer.conversation,
        isCaptionEnabled: state.GameinarTranslationReducer.isConversationDisplay,
        isTranslationEnabled: state.GameinarReducer.isTranslationEnabled,
        isMinimized: state.GameinarReducer.isMinimized,
    }
}

const mapDispatchToProps = (dispatch) => {
    return {
        translationReceived: (payload) => dispatch(translationReceived(payload)),
    }
}
export default connect(mapStateToProps, mapDispatchToProps)(GameinarSpeechTranslation)
// export default GameinarSpeechTranslation
