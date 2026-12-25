// Merge inside android { }; replace supplied application IDs.
// App labels are defined in app/src/<flavor>/res/values/strings.xml.
flavorDimensions += "environment"
productFlavors {
    create("sit") {
        dimension = "environment"
        applicationId = "__BASE_ID__.sit"
    }
    create("uat") {
        dimension = "environment"
        applicationId = "__BASE_ID__.uat"
    }
    create("preprod") {
        dimension = "environment"
        applicationId = "__BASE_ID__.preprod"
    }
    create("production") {
        dimension = "environment"
        applicationId = "__BASE_ID__"
    }
}
