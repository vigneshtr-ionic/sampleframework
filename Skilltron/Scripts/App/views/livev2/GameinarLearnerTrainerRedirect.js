import PropTypes from 'prop-types'
import React, {Component} from 'react'
import {connect} from 'react-redux';
import {JOIN_SESSION, MAXIMIZE_SESSION} from './GameinarActionTypes';

class GameinarLearnerTrainerRedirect extends Component {
    componentDidMount() {
        const {
            joinSession, user, userContext,
            ...others
        } = this.props
        if (joinSession) {
            let gameinarSession = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA)
            let gameinarData = JSON.parse(gameinarSession || "{ }");
            if (!this.props.isInstructor && gameinarData.isJoined) {
                if (this.props.gameinarSessionId !== gameinarData.gameinarSessionId) {
                    Skilltron.app.AppHelper.showToast({
                        toastText: S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionAlreadyRunningSession")
                    });
                }
                this.props.maximizeSession(gameinarData);
                var redirectToUrl = this.props.user.getStartPageForUser(this.props.userContext);
                Skilltron.app.AppHelper.replaceUrl(redirectToUrl);
                return;
            }
            this.props.joinSession({
                ...others,
                moduleSessionRecordId: gameinarData.moduleSessionRecordId || "",
                isJoined: true,
            })
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA, JSON.stringify({
                ...gameinarData,
                ...others,
                isJoined: true,
            }))

        }
    }

    render() {
        return (
            <div></div>
        )
    }
}

const mapDispatchToProps = (dispatch) => {

    return {
        maximizeSession: () => dispatch({type: MAXIMIZE_SESSION}),
        joinSession: (data) => {
            dispatch({type: JOIN_SESSION, payload: data})
        }
    }
}
export default connect(null, mapDispatchToProps)(GameinarLearnerTrainerRedirect)
