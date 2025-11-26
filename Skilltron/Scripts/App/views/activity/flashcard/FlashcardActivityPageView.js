Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.FlashcardActivityPageView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        flashCardPage:React.PropTypes.object,
        onSelectCurrentItem:React.PropTypes.func,
        activeItem:React.PropTypes.object,
        onSaveOperation:React.PropTypes.func,
        isLearner:React.PropTypes.bool,
        deleteCurrentPage:React.PropTypes.func,
        onItemDeletion:React.PropTypes.func,
        isDeletionOverlayVisible:React.PropTypes.bool,
        cancelDeletion:React.PropTypes.func,
        canEdit:React.PropTypes.bool,
        activityId:React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            flashCardPage:{},
            onSelectCurrentItem:Utils.emptyFn,
            onSaveOperation:Utils.emptyFn,
            isLearner:true,
            deleteCurrentPage:Utils.emptyFn,
            onItemDeletion:Utils.emptyFn,
            isDeletionOverlayVisible:false,
            cancelDeletion:Utils.emptyFn,
            canEdit:false
        };
    },

    getInitialState: function () {
        return {
            displayItemAdditionBubble: false
        };
    },

    componentDidMount: function () {
        if (this.props.flashCardPage.pageItems.length === 0) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            });
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        }
    },

    showEmptyData: function () {
        var toRenderBubbles = "";
        if(this.props.canEdit){
            if (this.state.displayItemAdditionBubble) {
                toRenderBubbles = (
                    <div className="add-view-buttons-container">
                        <AppButton buttonIconCls="icon-text-item" buttonLabel={S.getLocaleText("flashCardView.addTextButtonLabel")} buttonCls="add-item text-uppercase"
                                   clickHandler={this.addItemToFlashCard}
                                   buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.TEXT}/>
                        <AppButton buttonIconCls="icon-image-item" buttonLabel={S.getLocaleText("flashCardView.addImageButtonLabel")} buttonCls="add-item text-uppercase"
                                   clickHandler={this.addItemToFlashCard}
                                   buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE}/>
                        <AppButton buttonIconCls="icon-add2" buttonLabel={S.getLocaleText("flashCardView.insertItemButtonLabel")}
                                   buttonCls="add-main-item text-uppercase" clickHandler={this.enableItemAdditionPopup}
                                   disabled={true}/>
                        <AppButton buttonIconCls="icon-video" buttonLabel={S.getLocaleText("flashCardView.addVideoButtonLabel")} buttonCls="add-item text-uppercase"
                                   clickHandler={this.addItemToFlashCard}
                                   buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.VIDEO}/>
                        <AppButton buttonIconCls="icon-audio" buttonLabel={S.getLocaleText("flashCardView.addAudioButtonLabel")} buttonCls="add-item text-uppercase invisible"
                                   clickHandler={this.addItemToFlashCard}
                                   buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.AUDIO} disabled={true}/>
                    </div>
                );
            } else {
                toRenderBubbles = (
                    <AppButton buttonIconCls="icon-add2" buttonLabel={S.getLocaleText("flashCardView.insertItemButtonLabel")} buttonCls="add-main-item text-uppercase"
                               clickHandler={this.toggleItemAdditionPopup}/>
                );
            }
        }

        return (
            <div className="flashcard-page-container empty-data">
                <div className="flashcard-page">
                    {toRenderBubbles}
                    {this.renderDeletionOverlay()}
                </div>
            </div>
        );
    },

    toggleItemAdditionPopup: function () {
        this.setState({displayItemAdditionBubble: !this.state.displayItemAdditionBubble});
    },

    addItemToFlashCard: function (e, itemType) {
        var pageItem = this.props.flashCardPage;
        var latestItemAdded = pageItem.insertPageItem(itemType);

        this.setState({
            displayItemAdditionBubble: false,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        }, function () {
            this.props.onSelectCurrentItem(latestItemAdded);
        });
    },

    showFetchingMessage: function () {
        return (
            <div/>
        );
    },

    showData: function () {
        var toRenderBubbles = "",deletePageButton = "";
        if (this.props.canEdit) {
            if (this.state.displayItemAdditionBubble) {
                toRenderBubbles = [
                    <div className="add-view-buttons-container floating-type" key={1}>
                        <AppButton buttonIconCls="icon-text-item" buttonCls="add-item text-uppercase" clickHandler={this.addItemToFlashCard} buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.TEXT} />
                        <AppButton buttonIconCls="icon-image-item" buttonCls="add-item text-uppercase" clickHandler={this.addItemToFlashCard} buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE} />
                        <AppButton buttonIconCls="icon-video" buttonCls="add-item text-uppercase" clickHandler={this.addItemToFlashCard} buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.VIDEO}  />
                        <AppButton buttonIconCls="icon-audio" buttonCls="hide add-item text-uppercase" clickHandler={this.addItemToFlashCard} buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.AUDIO}  disabled={true}/>
                    </div>,
                    <AppButton key={2} buttonIconCls="icon-add2" buttonCls="add-main-item semi-circle text-uppercase" clickHandler={this.toggleItemAdditionPopup}/>
                ];
            } else {
                toRenderBubbles = (
                    <AppButton buttonIconCls="icon-add2" buttonCls="add-main-item semi-circle text-uppercase" clickHandler={this.toggleItemAdditionPopup}/>
                );
            }
        }

        return (
            <div className="flashcard-page-container" onClick={this.removeItemFocus}>
                <div className="flashcard-page">
                    <div className="item-collection">
                        {this.getFlashcardPageItems()}
                    </div>
                    {toRenderBubbles}
                    {this.renderDeletionOverlay()}
                </div>
                {deletePageButton}
            </div>
        );
    },

    renderDeletionOverlay:function(){
        var toRender = "";
        if (this.props.isDeletionOverlayVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("flashCardView.removePageConfirmationText")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.props.deleteCurrentPage}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.props.cancelDeletion}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    getFlashcardPageItems: function () {
        return this.props.flashCardPage.pageItems.map(function (pageItem) {
            var isPageActive = (this.props.activeItem) ? this.props.activeItem.pageItemId === pageItem.pageItemId : false;
            return <SkilltronUI.view.FlashcardPageItemView
                flashcardPageItem={pageItem}
                user={this.props.user}
                onSelection={this.props.onSelectCurrentItem}
                onDeletion={this.deleteItemFromPage}
                isLearner={this.props.isLearner}
                isActive={isPageActive}
                activityId={this.props.activityId}
                key={pageItem.pageItemId}/>
        }, this);
    },

    deleteItemFromPage: function (pageItem) {
        this.props.onItemDeletion(this.props.flashCardPage.pageId, pageItem)
    },

    removeItemFocus: function () {
        // removing active item
        if (this.props.activeItem) {
            this.props.onSelectCurrentItem(null);
        }
    },

    onSaveOperation: function () {
        this.props.onSaveOperation();
    }

});
