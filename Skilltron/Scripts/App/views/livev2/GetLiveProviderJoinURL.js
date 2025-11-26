import React, { Component } from 'react'
import { connect } from 'react-redux';
import { JOIN_SESSION, MAXIMIZE_SESSION } from './GameinarActionTypes';
import getErrorMessage from '../../errors/baseErrorCode';
import CorporateUserConfirmationAlertV2 from '../../components/CorporateUserConfirmationAlertV2';

class GameinarLearnerTrainerRedirect extends Component {
    componentDidMount() {
        var me = this;
        const { userId, sessionId } = this.props;
        Skilltron.app.AppHelper.showLoadingMask();
        var apiUrl = `api/live/sessions/1/${sessionId}/link`;
        
        var getLiveProviderLink = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getLiveMicroServiceAPIUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callback: function (data) {
                var joinLink = JSON.parse(data);
                if (joinLink) {
                    me.redirectUserToConferenceTool(joinLink);
                } else {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("admin.administrationView.accessabilityNoPermissionForLiveSession"),
                        okButtonClickHandler: function () {
                            me.navigateToUserStartPage()
                        }
                    });
                }
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        getLiveProviderLink.submitRequest({
            errorHandler: function (errorCode,errorText,errorMessage) {
                const response = JSON.parse(errorMessage);
                const message = getErrorMessage(response?.errorCode) || response?.errorMessage;

                if(errorMessage){
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: message,
                        okButtonClickHandler () {
                            me.navigateToUserStartPage()
                        }
                    });  
                }
            }
        });
    }

    navigateToUserStartPage =()=>{
        const { user, userContext } = this.props;
        const url = user.getStartPageForUser(userContext);                               
        
        Skilltron.app.AppHelper.navigateToUrl(url);

    }

    onRedirectUserToConferenceTool =(urlToNavigate)=>{
        
        this.navigateToUserStartPage();

        //Open a new window and add a web address to navigate to skip browser blocking
        let newTab = window.open();
        newTab.location.href = urlToNavigate;

        Skilltron.app.AppHelper.hideUserAlert();
           
    }

    redirectUserToConferenceTool =(urlToNavigate)=>{
        return (
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"user-alert-overlay"}>
                        <CorporateUserConfirmationAlertV2 
                            ctrCls={"live-redirection-overlay"}
                            yesButtonText={S.getLocaleText("common.continue")}
                            noButtonText={S.getLocaleText("common.cancelButton")}
                            onSubmit={()=>this.onRedirectUserToConferenceTool(urlToNavigate)}
                            messageText={S.getLocaleText("admin.administrationView.redirectToConferenceToolLabel")}
                            onCancel= {()=>{
                                this.navigateToUserStartPage()
                                Skilltron.app.AppHelper.hideUserAlert()}}/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            }) 
        )
    }


    render() {
            return (
                <div></div>
            )
            
    }
}

const mapDispatchToProps = (dispatch) => {
    return {
        maximizeSession: () => dispatch({ type: MAXIMIZE_SESSION }),
        joinSession: (data) => {
            dispatch({ type: JOIN_SESSION, payload: data })
        }
    }
}

export default connect(null, mapDispatchToProps)(GameinarLearnerTrainerRedirect);
