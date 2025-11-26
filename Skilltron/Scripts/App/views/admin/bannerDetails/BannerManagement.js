/**
 * Created by shanu on 01-04-2020.
 */
import { DisprzSlider, AutomationIdPrefixProvider, DisprzBanner,BannerTypes } from '@disprz/components';
import ModuleFederatedReactAdapter from '../../../components/ModuleFederatedReactAdapter';
import InfoIconTooltip from '../../../components/InfoIconTooltip';
import Banner from "../../../components/Banner";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.BannerManagement = React.createClass({
    propTypes: {
        user: React.PropTypes.object
    },

    getInitialState: function () {
        const bannerHeight = this.props.user.getBannerHeight()
        this.initialBannerHeight=bannerHeight
        this.dragItem = null
        this.dragOverItem = null
        return {
            viewState: 1, // 1 - list, 2 - ADd/Edit form
            banners: [],
            bannerToEdit: null,
            canShowExpandedView: false,
            expandedIndex: null,
            bannerNameCheckInProgress: false,
            doesBannerNameExists: false,
            bannerHeight: bannerHeight,
            isBannerHeightButtonDisabled: true,
            canShowLocalizedOverlay:false
        }
    },


    componentDidMount: function () {
        var banners = Object.assign([], this.props.user.getLearnerLandingPageConfiguration().banners);
        this.setState({
            banners: banners,
            viewState: banners.length === 0 ? 2 : 1, // If no banner are there we can show "Add banner form"
        });

    },

      handleExpand: function(index) {
        this.setState({
            expandedIndex: index === this.state.expandedIndex ? null : index
        })
      },

      isValidBannerName: function (bannerName, bannerId) {
        this.setState({
            bannerNameCheckInProgress: true,
        }, () => {
            const banners = this.state.banners;
            let isBannerNameExists = false;
            const isDuplicateBannerName = (banner) => banner.bannerName.trim().toLowerCase() === bannerName.trim().toLowerCase();
            if (bannerId) {
                const filteredBanners = banners?.filter(banner => banner.bannerId !== bannerId);
                isBannerNameExists = filteredBanners.some(isDuplicateBannerName);
            }
            else {
                isBannerNameExists = banners?.some(isDuplicateBannerName);
            }
            this.setState({
                doesBannerNameExists: isBannerNameExists,
                bannerNameCheckInProgress: false,
        })
        });
      },
      handleSliderChange:function(start, end, multiplier, value){
        this.setState({bannerHeight:value, isBannerHeightButtonDisabled: value == this.initialBannerHeight})
      },

    render: function () {
        var toRender = "";
        if (this.state.viewState === 1) {
            toRender = this.renderBannerList();
        } else if (this.state.viewState === 2) {
            var additionalProps = {};
            if (this.state.bannerToEdit) {
                var bannerNo = this.state.banners.indexOf(this.state.bannerToEdit) + 1;
                var targetAudienceForBanner = this.props.user.getTargetAudienceForBanner(this.state.bannerToEdit.bannerId);
                additionalProps = {
                    formTitle: S.getLocaleText("admin.bannerManagement.editBannerDetailsLabel").format(bannerNo),
                    targetAudienceCriteria: targetAudienceForBanner ? targetAudienceForBanner.udfAssociations : []
                };
            }
            toRender =
                <SkilltronUI.view.admin.AddNewBanner bannerObject={this.state.bannerToEdit} user={this.props.user}
                                                     onSave={this.refreshBannerList}
                                                     onCancel={this.backToBannerList}
                                                     validateBannerName={this.isValidBannerName}
                                                     doesBannerNameCheckInProgress={this.state.bannerNameCheckInProgress}
                                                     doesBannerNameExists={this.state.doesBannerNameExists} {...additionalProps}/>
        }
        return toRender;
    },
    
    renderBannerList: function () {
        var bannerData = this.state.banners.sort((x, y) => x.bannerOrder - y.bannerOrder).map(function (bannerData, i) {
            return <SkilltronUI.view.admin.BannerItemDisplay key={i} bannerNumber={i + 1}
                                                             index={i}
                                                             bannerObject={bannerData}
                                                             onEdit={this.editBanner}
                                                             onDelete={this.deleteBanner}
                                                             onDragStart={this.dragStart}
                                                             onDragEnter={this.dragEnter}
                                                             onDrop={this.drop}
                                                             isExpanded={bannerData.bannerId === this.state.expandedIndex}
                                                             onExpand={this.handleExpand}/>;
        }, this);

        return (
                <div className="banners-container">
                <div className={"banner-management-ctr"}>
                <Scrollbars>
                    <div className={"heading-ctr"}>
                        <div className={"heading-text"}>{S.getLocaleText("admin.bannerManagement.title")}</div>
                        <div className='banner-height-icon-setting'>
                            <AppButton buttonIconCls="icon-settings" buttonIconColor='black' clickHandler={()=>{this.setState({canShowLocalizedOverlay:true})}}/>
                        </div>
                        <AppButton buttonLabel={S.getLocaleText("admin.bannerManagement.addBannerButtonLabel")}
                                   buttonIconCls="icon-add" buttonCls={"add-new-banner-button"}
                                   clickHandler={this.addNewBanner}/>
                    </div>
                    <ul className="banner-listing">
                        {bannerData}
                    </ul>
                    </Scrollbars>
                    {this.state.canShowLocalizedOverlay && (<SkilltronUI.util.LocalizedOverlay ctrCls="banner-height-overlay">
                        <div className={"banner-height-heading"}>
                            <div className={"heading-text"}>{S.getLocaleText("admin.bannerManagement.updateHeight.title")}</div>
                        </div>
                        <div style={{padding:'0px 10px 10px 15px'}}>
                            <Banner bannerMsg={S.getLocaleText("admin.bannerManagement.updateHeight.bannerMessage")} ctrCls={"banner-height-ctr"}/>
                        </div>
                        <div className="banner-height-image-container">
                            <img src={this.state.banners[0]?.imageUrl} alt="banner Image" style={{height:`${this.state.bannerHeight}%`}}/>
                            <div className="image-overlay" style={{height:`${100-this.state.bannerHeight}%`}}></div>
                        </div>
                        <div className={"banner-height-display-text"}>
                            <div className={"heading-text"}>
                                {`${S.getLocaleText("admin.bannerManagement.updateHeight.bannerHeight")}: `}
                                <span>{this.state.bannerHeight}</span>%
                            </div>
                        </div>
                        <ModuleFederatedReactAdapter>
                            <AutomationIdPrefixProvider value="disprz-slider">
                                <DisprzSlider ctrCls="banner-height-slider" type="continuous_slider" start= {0} end= {100} size='small' onChange={this.handleSliderChange} defaultValue={this.initialBannerHeight} min={20} max={90} />
                            </AutomationIdPrefixProvider>
                        </ModuleFederatedReactAdapter>
                        <div className='banner-height-buttons'>
                            <AppButton buttonLabel={S.getLocaleText("admin.bannerManagement.updateHeight.updateBannerHeightButton")}
                                                buttonIconCls="icon-add" buttonCls={"add-height-button"}
                                                clickHandler={this.addBannerHeight} disabled={this.state.isBannerHeightButtonDisabled}/>
                            <AppButton buttonLabel={S.getLocaleText("common.cancelButton")}
                                                buttonIconCls="icon-add" buttonCls={"cancel-button"}
                                                clickHandler={()=>{this.setState({canShowLocalizedOverlay:false, isBannerHeightButtonDisabled:true, bannerHeight:this.initialBannerHeight})}}/> 
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>)}
                </div>
                </div>
            );
    },

    deleteBanner: function (bannerToRemove, bannerNumber) {
        var bannersPostDeletion = this.state.banners, me = this;
        bannersPostDeletion.splice(bannerNumber - 1, 1);

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.bannerManagement.removeBannerInProgress")});
        var deletebanner = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/bannermanagement/deleteBanner"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(bannerToRemove),
            callback: function (result) {
                Skilltron.app.AppHelper.hideLoadingMask();
                if (result) {
                    me.props.user.updateBannersUnderLearnerLandingPageConfiguration(bannersPostDeletion);
                    me.refreshBannerList(bannersPostDeletion);
                } else {
                    console.log("Application Settings not updated");
                }
            }
        });
        deletebanner.submitRequest();
    },

    addNewBanner: function () {
        this.setState({
            viewState: 2,
            bannerToEdit: null // banner object is null for a new banner
        });
    },
    addBannerHeight: function(){
        var me=this
        const bannerHeightUpdateReq={
            bannerHeight:this.state.bannerHeight
        }
        var msg = S.getLocaleText("admin.bannerManagement.updateHeight.saveBannerHeightInProgress");
        Skilltron.app.AppHelper.showLoadingMask({text: msg});
        var saveModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/bannermanagement/updateBannersHeight"),
            parameterString: JSON.stringify(bannerHeightUpdateReq),
            callback (data) {
                if(data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.props.user.setBannerHeight(me.state.bannerHeight)
                    me.initialBannerHeight = me.state.bannerHeight
                }
            }   
        });
        saveModuleOperation.submitRequest();

    },
    editBanner: function (banner) {
        this.setState({
            viewState: 2,
            bannerToEdit: banner
        });
    },

    backToBannerList: function () {
        this.setState({
            viewState: 1,
            bannerToEdit: null
        });
    },

    refreshBannerList: function (newBannerList) {
        this.setState({
            viewState: 1,
            banners: newBannerList,
            bannerToEdit: null
        });
    },

    updateBannersOrder: function (updatedBanners) {
        var me = this;
        const updatedBannersOrder = [];
        updatedBanners.map(banner => updatedBannersOrder.push({
            "bannerId": banner.bannerId,
            "bannerOrder": banner.bannerOrder
        }))
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.bannerManagement.updateBannersOrder")});
        var updateBannersOrder = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/bannermanagement/updateBannersOrder"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(updatedBannersOrder),
            callback: function (result) {
                Skilltron.app.AppHelper.hideLoadingMask();
                if (result) {
                    me.props.user.updateBannersUnderLearnerLandingPageConfiguration(updatedBanners);
                    me.refreshBannerList(updatedBanners);
                } else {
                    console.log("Banners Order not updated");
                }
            }
        });
        updateBannersOrder.submitRequest();
    },

    dragStart: function (e, position) {
        this.dragItem = position;
      },

    dragEnter: function (e, position) {
        this.dragOverItem = position;
      },

    drop: function (e) {
        e.preventDefault();
        if (this.dragItem === this.dragOverItem) return;
        const updatedBanners = [...this.state.banners];
        const dragItemContent = updatedBanners[this.dragItem];
        updatedBanners.splice(this.dragItem, 1);
        updatedBanners.splice(this.dragOverItem, 0, dragItemContent);
        updatedBanners.forEach((banner, index) => banner.bannerOrder = index + 1)
        this.setState({
            banners: updatedBanners
        });
        this.updateBannersOrder(updatedBanners);
        this.dragItem = null;
        this.dragOverItem = null;
      },

});
