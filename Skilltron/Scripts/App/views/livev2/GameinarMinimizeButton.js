import React, {Component} from 'react'
import {connect} from 'react-redux'
import AppHelper from '../../AppHelper'
import {CAPTION_HANDLER, COMMON_DATA, CONTINUE_TO_GAMEINAR, MAXIMIZE_SESSION} from './GameinarActionTypes'

class GameinarMinimizeButton extends Component {


    maximizeSession = () => {
        AppHelper.maximizeSession(this.props)
        document.body.classList.remove('minimize');
        this.props.commonDataload({ changesHappendinGameinar: false });
    }

    micHandle = () => {
        let message = {
            mic: !this.props.mic
        }
        this.props.onButtonMicClick();
    }

    showCaption=()=>{
          this.props.onCaptionShow(!this.props.isCaptionEnabled);
    }
    render() {
        if (this.props.isMinimized) {
            return <div className={`gameinar_items ${this.props.changesHappendinGameinar && "changesingameinar"}`}
                        style={{
                            bottom: AppHelper.isChatEnabled(this.props.user) ? "100px" : ""
                        }}>
                      <div className='gameinar-minimize'>
                    <div key="userInputReq" className={"item-row {0} {1}".format("", "")}>
           <span className={"wrapper"} onClick={this.maximizeSession}>
             <img className="premium-points-icon" src={"Images/{0}.png".format("gameinar-logo")}/>
           </span>
                    </div>
                </div>
                {this.props.isJoinWithoutAv && <div className='mute'><AppButton
                    buttonIconCls={this.props.mic ? "icon-app-mic" : "icon-app-mic-muted"}
                    buttonCls="button-reupload"
                    isNewIcon={ true}
                    clickHandler={this.micHandle}
                /></div>}
                           {this.props.isTranslationEnabled&&  <div className='caption' onClick={this.showCaption} >
                         {this.props.isCaptionEnabled?<img className="premium-points-icon" src={"Images/{0}.svg".format("cc-on")}/>:
                     <img className="premium-points-icon" src={"Images/{0}.svg".format("cc-off")}/>}
                     </div>}
            </div>
        } else {
            return <div></div>
        }

    }

}


const mapDispatchToProps = (dispatch) => {
    return {
        maximizeSession: () => {
            dispatch({type: MAXIMIZE_SESSION})
        },
        continueTogameinar: () => dispatch({type: CONTINUE_TO_GAMEINAR}),
        commonDataload: (payload) => dispatch({type: COMMON_DATA, payload}),
        onCaptionShow: (payload) => dispatch({type: CAPTION_HANDLER, payload}),
    }
}

const mapStateToProps = (state) => {
    return {
        isMinimized: state.GameinarReducer.isMinimized,
        isLearner: state.GameinarReducer.isLearner,
        mic: state.GameinarReducer.mic,
        isJoinWithoutAv: state.GameinarReducer.isJoinWithoutAv,
        isJoined: state.GameinarReducer.isJoined,
        changesHappendinGameinar: state.GameinarReducer.changesHappendinGameinar,
        isTranslationEnabled: state.GameinarReducer.isTranslationEnabled,
        isCaptionEnabled: state.GameinarTranslationReducer.isConversationDisplay
    }
}
export default connect(mapStateToProps, mapDispatchToProps)(GameinarMinimizeButton)



