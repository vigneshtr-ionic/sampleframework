import { Component } from "react";
const withBanner = (ComponentToWrap) => {

    return class extends Component {
        constructor(props) {
            super(props);

            this.state = {
              checkedIndex: 0,
              actionConfig: [],
              isLoading: this.getModuleIDsFromBannerConfig().length > 0
            }
        }

        componentDidMount () {
          var me = this;
          var moduleIds = this.getModuleIDsFromBannerConfig();
          if (moduleIds.length > 0) {
              var getLearnerCourseLink = new Heuristix.AjaxCaller({
                  serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/checkUserEnrollmentToModules?moduleIds={0}"
                      .format(JSON.stringify(moduleIds))),
                  callType: Heuristix.AjaxCaller.MethodTypes.GET,
                  callback: function (response) {
                      var data = JSON.parse(response);
                      me.setState({
                          actionConfig: data,
                          isLoading: false
                      });
                  }
              });
              getLearnerCourseLink.submitRequest();
          }
          setTimeout(function () {
              me.startSlide();
          }, 500);
      }

      componentWillUnmount () {
        clearInterval(this.slideInterval);
      }
      
      getModuleIDsFromBannerConfig = () => {
        var moduleIdGroup = (this.props.banners).filter(function (bannerData) {
            return typeof bannerData.actionConfig.moduleId !== "undefined";
        });
        var moduleIds = moduleIdGroup.map(function (module) {
            return module.actionConfig.moduleId;
        });
        return moduleIds;
      }
        
      handleClickAction = (actionConfig) => {
        if (actionConfig.moduleId) {
            if (!actionConfig.isEnrolled) {
                Skilltron.app.AppHelper.navigateToUrl("/landingpage/{0}".format(actionConfig.moduleId));
            } else {
                switch (actionConfig.moduleType) {
                    case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                    case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                        Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(actionConfig.moduleId));
                        break;
                    case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                        Skilltron.app.AppHelper.navigateToUrl("/l/module/join/livesession/{0}".format(actionConfig.lessonId));
                        break;
                    case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                        window.open(actionConfig.moduleUrl);
                        break;
                }
            }
        } else if (actionConfig.searchString) {
            if(this.props.user.isCerebroSearchEnabled()) {
                Skilltron.app.AppHelper.navigateToUrl(`/l/searchV2/${actionConfig.searchString}`, false);
            } else {
                Skilltron.app.AppHelper.fire('corporateflow:clicklearningpartner', actionConfig.searchString);
            }
        } else if (actionConfig.url) {
            if (actionConfig.url.startsWith("http")) {
                window.open(actionConfig.url, "_blank");
            } else {
                Skilltron.app.AppHelper.navigateToUrl(actionConfig.url);
            }
        }
      }

      handleCarousel = (index) => {
        this.setState({
            checkedIndex : index
        })
      }

      startSlide = () => {
        var me = this;
        var currentIndex = this.state.checkedIndex;
        if (this.slideInterval !== null && !this.slideInterval) {
            var interval = setInterval(function () {
                if (currentIndex === me.props.banners.length - 1) {
                    currentIndex = 0;
                } else {
                    currentIndex = currentIndex + 1;
                }
                me.setState({
                    checkedIndex: currentIndex
                })
            }, 15000);

            this.slideInterval = interval;
        }
    }

    stopSlide = () => {
        clearInterval(this.slideInterval);
        this.slideInterval = null;
    }

    startSlideOnMouseLeave = () => {
        this.slideInterval = 0;
        this.startSlide();
    }
    
    rightButtonChange = () => {
        var currentIndex = this.state.checkedIndex;
        if (currentIndex === this.props.banners.length - 1) {
            currentIndex = 0;
        } else {
            currentIndex = currentIndex + 1;
        }
        this.setState({
            checkedIndex: currentIndex
        })
        this.stopSlide();
    }

    leftButtonChange = () => {
        var currentIndex = this.state.checkedIndex;
        if (currentIndex === 0) {
            currentIndex =  this.props.banners.length - 1;
        } else {
            currentIndex = currentIndex - 1;
        }
        this.setState({
            checkedIndex: currentIndex
        })
        this.stopSlide();
    }


      render() {
          return (
            <ComponentToWrap
              {...this.props}
              handleClickAction={this.handleClickAction}
              stopSlide={this.stopSlide}
              startSlideOnMouseLeave={this.startSlideOnMouseLeave}
              rightButtonChange={this.rightButtonChange}
              leftButtonChange={this.leftButtonChange}
              checkedIndex={this.state.checkedIndex}
              actionConfig={this.state.actionConfig}
              isLoading={this.state.isLoading}
              handleCarousel={this.handleCarousel}
            />
          );
        }
    } 
}

export default withBanner;