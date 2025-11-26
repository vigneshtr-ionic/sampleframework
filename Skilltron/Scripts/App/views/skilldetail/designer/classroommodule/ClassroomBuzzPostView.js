import React from "react";

class ClassRoomBuzzPostView extends React.Component{
    constructor(props) {
        super(props);
        this.state = {
            showBuzzPost: false,
            buzzPost: null
        }
    }

    toggleBuzzPost(){
        this.setState((prevState)=> ({
            showBuzzPost: !prevState.showBuzzPost
        }))
    }

    generatePostId(buzzPostToSave, callback){
        const me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("buzzView.listing.preparingUploadMsg")});
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/createBuzzPost"),
            parameterString: JSON.stringify(buzzPostToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                const response = JSON.parse(data);
                let buzzPostData = new Skilltron.model.BuzzPostItem(buzzPostToSave);
                buzzPostData.buzzPostId = response.buzzPostId;
                me.setState({
                    buzzPost: buzzPostData
                },()=> {
                    if (typeof callback === "function") {
                        callback();
                    }
                });
            }
        }).submitRequest();
    }

    getBuzzPost(buzzContent){
        return new Skilltron.model.BuzzPostItem({
            isNewPost: true,
            createdBy: this.props.user.userId,
            authorName: this.props.user.getFullName(),
            buzzPostType: this.state.currentBuzzType,
            authorProfileImage: this.props.user.userImage,
            buzzPostType: this.props.buzzPostType.buzzPostTypeId,
            buzzPostContent: buzzContent,
            audiences: [this.props.data.participantId],
            status: Skilltron.model.BuzzPostItem.BuzzPostStatus.DRAFT,
            buzzPostShareType: Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC,
            buzzPostMetaData: JSON.stringify({allowPrivateArchiving: true, batchId: this.props.data.batchId})
        });
    }

    renderBuzzPost(){
        const {data, skillName, user} = this.props;
        const buzzContent = S.getLocaleText("skillDetailedView.creation.classroomDocumentShareMessage").format(data.participantName, skillName, "{0} {1}".format(user.firstName, this.props.user.lastName));
        const richText = Skilltron.app.RichTextHelper.convertStringToRichText(buzzContent);
        const buzzPostData = this.getBuzzPost(richText);
        return (
            <div className="local-overlay full-app-overlay buzz-post-overlay">
                <div className="buzz-home-container">
                    <AppButton
                        buttonCls="close-btn"
                        buttonIconCls="corp-close-icon"
                        isNewIcon={true}
                        clickHandler={()=> this.props.onClose()}
                        />
                    <SkilltronUI.view.buzz.BuzzPostCreationForm
                        user={this.props.user}
                        isSpecificUser={true}
                        contextId={this.props.moduleId}
                        programId={this.props.programId}
                        buzzPostData={this.state.buzzPost || buzzPostData}
                        allowedPrograms={this.props.allowedPrograms}
                        allowedSkills={this.props.allowedSkills}
                        availableBuzzTypes={[this.props.buzzPostType]}
                        currentShareType={{allowRichText: true}}
                        onCancel={()=> this.props.onClose()}
                        onSave={()=> this.props.onClose()}
                        onPost={()=> this.props.onClose()}
                        onAttachmentsInit={(post, cb)=> this.generatePostId(post, cb)}
                    />
                </div>
            </div>
        )
    }

    render(){
        return (
            <div className="buzz-post-ctr">
                {this.renderBuzzPost()}
            </div>
        )
    }
}

ClassRoomBuzzPostView.propTypes={
    data: React.PropTypes.instanceOf(Skilltron.model.skill.ClassRoomParticipant).isRequired,
    user: React.PropTypes.instanceOf(Skilltron.model.CorpUser).isRequired,
    moduleId: React.PropTypes.number.isRequired,
    programId: React.PropTypes.number.isRequired,
    skillName: React.PropTypes.string.isRequired,
    allowedPrograms: React.PropTypes.array.isRequired,
    allowedSkills: React.PropTypes.array.isRequired,
    onClose: React.PropTypes.func.isRequired
}

export default ClassRoomBuzzPostView;
