Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.LXPTrainerViewNavigationMixin = {

    isNavigatedFromTrainerSkillsViewV2: function(skillCategoryId) {
        const isTrainerSkillsViewV2Enabled = this.props.user.isTrainerSkillsViewV2Enabled();
        const isLXPSkillCategory = Object.values(this.props.user.getConfiguredProgramCategoriesForLXP()).contains(skillCategoryId);
        return isTrainerSkillsViewV2Enabled && isLXPSkillCategory;
    },

    setLxpSkillsListingMetaData: function(listingType, skillId, skillFamilyId, skillCategoryId){
        if(!this.isNavigatedFromTrainerSkillsViewV2(skillCategoryId)) {
            return;
        }

        const trainerViewMeta = {
            listingType: listingType,
            skillId: skillId,
            skillFamilyId: skillFamilyId,
            skillCategoryId: skillCategoryId,
        };
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SKILLS_VIEWV2, JSON.stringify(trainerViewMeta));
    }
};

module.exports = SkilltronUI.mixin.LXPTrainerViewNavigationMixin;
